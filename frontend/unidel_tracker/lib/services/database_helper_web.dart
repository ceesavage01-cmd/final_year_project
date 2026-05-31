import 'dart:async';
import 'dart:math';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  final List<Map<String, dynamic>> _sessions = [];
  final List<Map<String, dynamic>> _locationPoints = [];
  final List<Map<String, dynamic>> _syncQueue = [];
  final List<Map<String, dynamic>> _batteryLog = [];
  int _nextLocationId = 1;
  int _nextSyncItemId = 1;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Map<String, dynamic>?> get database async => null;

  Future<String> createSession(
    String userId,
    String deviceId, {
    String? athleteName,
    String? coachId,
    String? coachName,
    String activityType = 'football',
  }) async {
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _sessions.add({
      'session_id': sessionId,
      'user_id': userId,
      'athlete_name': athleteName ?? userId,
      'coach_id': coachId,
      'coach_name': coachName,
      'activity_type': activityType,
      'start_time': DateTime.now().toIso8601String(),
      'status': 'active',
      'total_distance': 0.0,
      'total_duration': 0,
      'average_speed': 0.0,
      'synced_to_cloud': 0,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
    return sessionId;
  }

  Future<void> createSessionWithId(
    String sessionId,
    String userId,
    String deviceId, {
    String? athleteName,
    String? coachId,
    String? coachName,
    String activityType = 'football',
  }) async {
    final exists = _sessions.any((item) => item['session_id'] == sessionId);
    if (exists) return;

    _sessions.add({
      'session_id': sessionId,
      'user_id': userId,
      'athlete_name': athleteName ?? userId,
      'coach_id': coachId,
      'coach_name': coachName,
      'activity_type': activityType,
      'start_time': DateTime.now().toIso8601String(),
      'status': 'active',
      'total_distance': 0.0,
      'total_duration': 0,
      'average_speed': 0.0,
      'synced_to_cloud': 0,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>?> getActiveSession(String userId) async {
    for (final session in _sessions) {
      if (session['user_id'] == userId && session['status'] == 'active') {
        return session;
      }
    }
    return null;
  }

  Future<void> endSession(String sessionId) async {
    final points = _locationPoints.where((loc) => loc['session_id'] == sessionId).toList();
    final sessionIndex = _sessions.indexWhere((s) => s['session_id'] == sessionId);
    if (sessionIndex < 0) return;

    final session = _sessions[sessionIndex];
    if (points.isEmpty) {
      session['status'] = 'completed';
      session['end_time'] = DateTime.now().toIso8601String();
      session['updated_at'] = DateTime.now().toIso8601String();
      return;
    }

    final totalDistance = _calculateTotalDistance(points);
    final totalDuration = DateTime.now().difference(DateTime.parse(points.first['timestamp'] as String)).inSeconds;
    final averageSpeed = totalDuration > 0 ? (totalDistance / 1000) / (totalDuration / 3600) : 0.0;

    session['status'] = 'completed';
    session['end_time'] = DateTime.now().toIso8601String();
    session['total_distance'] = totalDistance;
    session['total_duration'] = totalDuration;
    session['average_speed'] = averageSpeed;
    session['updated_at'] = DateTime.now().toIso8601String();
  }

  Future<void> insertLocationPoint(
    String sessionId,
    double latitude,
    double longitude,
    double? accuracy,
    double? altitude,
    double? speed,
    double? bearing,
    bool isWithinGeofence, {
    DateTime? timestamp,
    int? heartRate,
    double? cadence,
    double? bodyTemperature,
  }
  ) async {
    _locationPoints.add({
      'id': _nextLocationId++,
      'session_id': sessionId,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'bearing': bearing,
      'heart_rate': heartRate,
      'cadence': cadence,
      'body_temperature': bodyTemperature,
      'timestamp': (timestamp ?? DateTime.now()).toIso8601String(),
      'is_within_geofence': isWithinGeofence ? 1 : 0,
      'synced_to_cloud': 0,
    });
  }

  Future<List<Map<String, dynamic>>> getUnsyncedLocations(String sessionId) async {
    return _locationPoints
        .where((loc) => loc['session_id'] == sessionId && loc['synced_to_cloud'] == 0)
        .toList();
  }

  Future<void> markLocationSynced(int locationId) async {
    final index = _locationPoints.indexWhere((loc) => loc['id'] == locationId);
    if (index >= 0) {
      _locationPoints[index]['synced_to_cloud'] = 1;
    }
  }

  Future<void> markLocationsSynced(List<int> locationIds) async {
    for (final locationId in locationIds) {
      await markLocationSynced(locationId);
    }
  }

  Future<void> addToSyncQueue(String sessionId, String dataType, String payload) async {
    _syncQueue.add({
      'id': _nextSyncItemId++,
      'session_id': sessionId,
      'data_type': dataType,
      'payload': payload,
      'retry_count': 0,
      'last_attempted': null,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingSyncItems() async {
    return List<Map<String, dynamic>>.from(_syncQueue);
  }

  Future<void> removeSyncItem(int id) async {
    _syncQueue.removeWhere((item) => item['id'] == id);
  }

  Future<void> incrementSyncRetry(int id) async {
    final index = _syncQueue.indexWhere((item) => item['id'] == id);
    if (index >= 0) {
      _syncQueue[index]['retry_count'] = (_syncQueue[index]['retry_count'] as int) + 1;
      _syncQueue[index]['last_attempted'] = DateTime.now().toIso8601String();
    }
  }

  Future<void> logBatteryLevel(String sessionId, int batteryLevel, bool isCharging) async {
    _batteryLog.add({
      'session_id': sessionId,
      'battery_level': batteryLevel,
      'is_charging': isCharging ? 1 : 0,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>> getSessionStats(String sessionId) async {
    final session = _sessions.firstWhere(
      (item) => item['session_id'] == sessionId,
      orElse: () => {},
    );
    if (session.isEmpty) return {};

    final locations = _locationPoints.where((item) => item['session_id'] == sessionId).toList();
    final totalDistance = _calculateTotalDistance(locations);

    return {
      'sessionId': sessionId,
      'totalDistance': totalDistance,
      'totalDuration': session['total_duration'] ?? 0,
      'averageSpeed': session['average_speed'] ?? 0.0,
      'pointsCount': locations.length,
      'isSynced': session['synced_to_cloud'] == 1,
    };
  }

  double _calculateTotalDistance(List<Map<String, dynamic>> points) {
    if (points.length < 2) return 0.0;

    double totalDistance = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      final lat1 = points[i]['latitude'] as double;
      final lon1 = points[i]['longitude'] as double;
      final lat2 = points[i + 1]['latitude'] as double;
      final lon2 = points[i + 1]['longitude'] as double;
      totalDistance += _haversineDistance(lat1, lon1, lat2, lon2);
    }
    return totalDistance;
  }

  double _haversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000.0;
    final dLat = _toRadian(lat2 - lat1);
    final dLon = _toRadian(lon2 - lon1);
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_toRadian(lat1)) * cos(_toRadian(lat2)) * sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _toRadian(double degree) {
    return degree * 3.141592653589793 / 180.0;
  }

  Future<void> cleanupOldSessions() async {}
}
