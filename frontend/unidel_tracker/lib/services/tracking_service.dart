import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import './database_helper.dart';
import '../config/app_config.dart';

const POLLING_INTERVAL = Duration(seconds: 5);

class SensorSnapshot {
  const SensorSnapshot({
    this.heartRate,
    this.cadence,
    this.bodyTemperature,
  });

  final int? heartRate;
  final double? cadence;
  final double? bodyTemperature;
}

class TrackingService {
  static final TrackingService _instance = TrackingService._internal();
  static bool _isTracking = false;
  
  final DatabaseHelper _db = DatabaseHelper();
  final Connectivity _connectivity = Connectivity();
  final String _baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: AppConfig.API_BASE_URL,
  );

  String? _currentSessionId;
  int _locationCount = 0;
  StreamSubscription<Position>? _positionSubscription;
  String _currentActivityType = 'football';
  String? _currentCoachId;
  String? _currentCoachName;
  String? _currentAthleteName;
  SensorSnapshot? _sensorSnapshot;

  factory TrackingService() {
    return _instance;
  }

  TrackingService._internal();

  bool get isTracking => _isTracking;
  String? get currentSessionId => _currentSessionId;
  int get locationCount => _locationCount;

  Map<String, String> get _requestHeaders {
    final apiKey = const String.fromEnvironment('API_KEY', defaultValue: AppConfig.API_KEY);
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (apiKey.isNotEmpty) {
      headers['X-API-Key'] = apiKey;
    }
    return headers;
  }

  Future<void> initializeService() async {
    await _ensureLocationAccess();
  }

  void setSensorSnapshot(SensorSnapshot? snapshot) {
    _sensorSnapshot = snapshot;
  }

  Future<void> startTracking(
    String userId,
    String deviceId, {
    String activityType = 'football',
    String? athleteName,
    String? coachId,
    String? coachName,
  }) async {
    await _ensureLocationAccess();
    _isTracking = true;
    _locationCount = 0;
    _currentActivityType = activityType;
    _currentAthleteName = athleteName ?? userId;
    _currentCoachId = coachId;
    _currentCoachName = coachName;

    _currentSessionId = await _createCloudSession(userId, deviceId);
    await _db.createSessionWithId(
      _currentSessionId!,
      userId,
      deviceId,
      athleteName: _currentAthleteName,
      coachId: _currentCoachId,
      coachName: _currentCoachName,
      activityType: _currentActivityType,
    );
    print('✓ Started tracking session: $_currentSessionId');
    await _startPositionStream();
  }

  Future<void> stopTracking() async {
    if (!_isTracking || _currentSessionId == null) return;

    _isTracking = false;
    await _positionSubscription?.cancel();
    _positionSubscription = null;

    await _updateSessionStatusCloud(_currentSessionId!, 'completed');
    await _db.endSession(_currentSessionId!);
    print('✓ Stopped tracking session: $_currentSessionId, $_locationCount locations');

    _currentSessionId = null;
  }

  Future<void> pauseTracking() async {
    if (_currentSessionId != null) {
      await _updateSessionStatusCloud(_currentSessionId!, 'paused');
    }
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
    print('⏸ Paused tracking');
  }

  Future<void> resumeTracking() async {
    if (!_isTracking) {
      if (_currentSessionId != null) {
        await _updateSessionStatusCloud(_currentSessionId!, 'active');
      }
      _isTracking = true;
      await _startPositionStream();
      print('▶ Resumed tracking');
    }
  }

  Future<void> _startPositionStream() async {
    await _positionSubscription?.cancel();
    await _captureCurrentPosition();
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: _buildLocationSettings(),
    ).listen((position) async {
      await _handlePosition(position);
    }, onError: (Object error) {
      print('⚠ Position stream error: $error');
    });
  }

  Future<void> _captureCurrentPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: _buildLocationSettings(),
      );
      await _handlePosition(position);
    } catch (e) {
      print('⚠ Initial position error: $e');
    }
  }

  Future<void> _handlePosition(Position position) async {
    if (!_isTracking || _currentSessionId == null) return;

    try {
      final isWithinGeofence = _isWithinUnidelGeofence(position.latitude, position.longitude);
      final timestamp = position.timestamp.toUtc();

      await _db.insertLocationPoint(
        _currentSessionId!,
        position.latitude,
        position.longitude,
        position.accuracy,
        position.altitude,
        position.speed,
        position.heading,
        isWithinGeofence,
        timestamp: timestamp,
        heartRate: _sensorSnapshot?.heartRate,
        cadence: _sensorSnapshot?.cadence,
        bodyTemperature: _sensorSnapshot?.bodyTemperature,
      );

      _locationCount++;
      await _syncToCloud();

    } catch (e) {
      print('⚠ Tracking error: $e');
    }
  }

  LocationSettings _buildLocationSettings() {
    if (kIsWeb) {
      return const LocationSettings(
        accuracy: LocationAccuracy.high,
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 1,
          intervalDuration: POLLING_INTERVAL,
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'UNIDEL athlete tracking active',
            notificationText: 'Live GPS tracking is running for the active athlete session.',
            enableWakeLock: true,
          ),
        );
      case TargetPlatform.iOS:
        return AppleSettings(
          accuracy: LocationAccuracy.best,
          activityType: ActivityType.fitness,
          pauseLocationUpdatesAutomatically: false,
          showBackgroundLocationIndicator: true,
        );
      default:
        return const LocationSettings(
          accuracy: LocationAccuracy.high,
        );
    }
  }

  Future<void> _syncToCloud() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      
      if (connectivityResult == ConnectivityResult.none) {
        print('📴 Offline - locations cached locally');
        return;
      }

      final unsyncedLocations = await _db.getUnsyncedLocations(_currentSessionId!);
      
      if (unsyncedLocations.isEmpty) return;

      final payload = {
        'session_id': _currentSessionId,
        'locations': [
          for (var loc in unsyncedLocations)
            {
              'latitude': loc['latitude'],
              'longitude': loc['longitude'],
              'accuracy': loc['accuracy'],
              'altitude': loc['altitude'],
              'speed': loc['speed'],
              'bearing': loc['bearing'],
              'heart_rate': loc['heart_rate'],
              'cadence': loc['cadence'],
              'body_temperature': loc['body_temperature'],
              'timestamp': loc['timestamp'],
            }
        ]
      };

      final response = await http.post(
        Uri.parse('$_baseUrl/api/telemetry'),
        headers: _requestHeaders,
        body: jsonEncode(payload),
      );
      
      if (response.statusCode == 200) {
        for (var loc in unsyncedLocations) {
          await _db.markLocationSynced(loc['id']);
        }
        print('☁️ Synced ${unsyncedLocations.length} locations');
      }
    } catch (e) {
      print('⚠ Sync error: $e');
    }
  }

  bool _isWithinUnidelGeofence(double latitude, double longitude) {
    return latitude >= 5.6600 &&
        latitude <= 5.6700 &&
        longitude >= 6.1940 &&
        longitude <= 6.2050;
  }

  Future<void> _ensureLocationAccess() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Enable GPS to track athletes.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw Exception('Location permission denied. Tracking requires location access.');
    }
  }

  Future<String> _createCloudSession(String userId, String deviceId) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/api/sessions'),
        headers: _requestHeaders,
        body: jsonEncode({
          'user_id': userId,
          'device_id': deviceId,
          'activity_type': _currentActivityType,
          'athlete_name': _currentAthleteName ?? userId,
          'coach_id': _currentCoachId,
          'coach_name': _currentCoachName,
          'wearable_enabled': _sensorSnapshot != null,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final sessionId = data['session_id']?.toString();
        if (sessionId != null && sessionId.isNotEmpty) {
          return sessionId;
        }
      }
    } catch (_) {
      // Fall through to local session ID for offline-first resilience.
    }

    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  Future<void> _updateSessionStatusCloud(String sessionId, String status) async {
    try {
      await http.put(
        Uri.parse('$_baseUrl/api/sessions/$sessionId'),
        headers: _requestHeaders,
        body: jsonEncode({'status': status}),
      );
    } catch (_) {
      // Keep local flow alive when network is unavailable.
    }
  }

  Future<Map> getSessionStats() async {
    if (_currentSessionId == null) {
      return {};
    }
    return await _db.getSessionStats(_currentSessionId!);
  }

  Future<void> cleanup() async {
    await _positionSubscription?.cancel();
  }
}
