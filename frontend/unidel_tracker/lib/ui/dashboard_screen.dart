import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import '../models/tracking_models.dart';
import '../services/tracking_service.dart';
import '../services/database_helper.dart';
import '../utils/solarized_theme.dart';

// ========== TRACKING PROVIDER ==========
class TrackingProvider extends ChangeNotifier {
  final TrackingService _trackingService = TrackingService();
  final DatabaseHelper _db = DatabaseHelper();
  final Connectivity _connectivity = Connectivity();

  TrackingState _state = TrackingState();
  Timer? _updateTimer;
  StreamSubscription? _connectivitySubscription;

  TrackingState get state => _state;
  bool get isTracking => _state.isTracking;
  ActivitySession? get currentSession => _state.currentSession;

  TrackingProvider() {
    _initializeListeners();
  }

  void _initializeListeners() {
    // Monitor connectivity
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((result) {
      _state = _state.copyWith(
        hasInternet: result != ConnectivityResult.none,
      );
      notifyListeners();
    });

    // Update UI every second
    _updateTimer = Timer.periodic(Duration(seconds: 1), (_) {
      if (_state.isTracking && _state.currentSession != null) {
        _state.currentSession!.totalDuration++;
        notifyListeners();
      }
    });
  }

  Future<void> startTracking(
    String userId,
    String deviceId, {
    String activityType = 'football',
    String? athleteName,
    String? coachId,
    String? coachName,
  }) async {
    try {
      await _trackingService.startTracking(
        userId,
        deviceId,
        activityType: activityType,
        athleteName: athleteName,
        coachId: coachId,
        coachName: coachName,
      );
      final sessionId = _trackingService.currentSessionId;
      
      _state = _state.copyWith(
        isTracking: true,
        currentSession: ActivitySession(
          sessionId: sessionId ?? '',
          userId: userId,
          athleteName: athleteName ?? userId,
          coachId: coachId,
          coachName: coachName,
          activityType: activityType,
          startTime: DateTime.now(),
        ),
        syncStatus: SyncStatus.idle,
      );
      notifyListeners();
    } catch (e) {
      print('Error starting tracking: $e');
    }
  }

  Future<void> stopTracking() async {
    try {
      await _trackingService.stopTracking();
      
      _state = _state.copyWith(
        isTracking: false,
      );
      notifyListeners();
    } catch (e) {
      print('Error stopping tracking: $e');
    }
  }

  Future<void> pauseTracking() async {
    try {
      await _trackingService.pauseTracking();
      _state = _state.copyWith(isTracking: false);
      notifyListeners();
    } catch (e) {
      print('Error pausing tracking: $e');
    }
  }

  Future<void> resumeTracking() async {
    try {
      await _trackingService.resumeTracking();
      _state = _state.copyWith(isTracking: true);
      notifyListeners();
    } catch (e) {
      print('Error resuming tracking: $e');
    }
  }

  Future<void> updateSessionStats() async {
    if (_state.currentSession == null) return;
    
    try {
      final stats = await _db.getSessionStats(_state.currentSession!.sessionId);
      
      _state.currentSession!.totalDistance = stats['totalDistance'] ?? 0.0;
      _state.currentSession!.averageSpeed = stats['averageSpeed'] ?? 0.0;
      _state.currentSession!.isSynced = stats['isSynced'] ?? false;
      
      _state = _state.copyWith(
        currentSession: _state.currentSession,
        syncStatus: _state.currentSession!.isSynced 
          ? SyncStatus.synced 
          : SyncStatus.offline,
      );
      notifyListeners();
    } catch (e) {
      print('Error updating stats: $e');
    }
  }

  Future<void> checkSyncStatus() async {
    if (_state.currentSession == null) return;
    
    // This would check with backend
    _state = _state.copyWith(
      syncStatus: _state.hasInternet ? SyncStatus.syncing : SyncStatus.offline,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _connectivitySubscription?.cancel();
    _trackingService.cleanup();
    super.dispose();
  }
}

// ========== MAIN DASHBOARD SCREEN ==========
class DashboardScreen extends StatefulWidget {
  final String userId;
  final String deviceId;
  final String athleteName;
  final String? coachId;
  final String? coachName;
  final String activityType;

  const DashboardScreen({
    required this.userId,
    required this.deviceId,
    this.athleteName = '',
    this.coachId,
    this.coachName,
    this.activityType = 'football',
    Key? key,
  }) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SolarizedDark.bgPrimary,
      appBar: AppBar(
        title: Text(
          'Activity Tracker',
          style: TextStyle(
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        backgroundColor: SolarizedDark.base02,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Consumer<TrackingProvider>(
                builder: (context, provider, _) {
                  return Tooltip(
                    message: '${provider.state.batteryLevel}% Battery',
                    child: Icon(
                      provider.state.batteryLevel > 50
                          ? Icons.battery_full
                          : provider.state.batteryLevel > 20
                              ? Icons.battery_std
                              : Icons.battery_alert,
                      color: provider.state.batteryLevel > 50
                          ? SolarizedDark.success
                          : provider.state.batteryLevel > 20
                              ? SolarizedDark.warning
                              : SolarizedDark.error,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: Consumer<TrackingProvider>(
        builder: (context, provider, _) {
          return SingleChildScrollView(
            child: SafeArea(
              child: Column(
                children: [
                  // Header with sync status
                  _buildSyncStatusBar(provider),
                  
                  SizedBox(height: 24),
                  
                  // Battery indicator
                  _buildBatteryIndicator(provider),
                  
                  SizedBox(height: 32),
                  
                  // Large counters
                  _buildCountersSection(provider),
                  
                  SizedBox(height: 40),
                  
                  // Tracking controls
                  _buildTrackingControls(provider),
                  
                  SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSyncStatusBar(TrackingProvider provider) {
    final syncStatus = provider.state.syncStatus;
    final color = _getSyncStatusColor(syncStatus);
    final icon = _getSyncStatusIcon(syncStatus);
    
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: SolarizedDark.base02,
        border: Border(
          bottom: BorderSide(color: SolarizedDark.base01, width: 1),
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.2),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(width: 12),
          Text(
            _getSyncStatusText(syncStatus),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          Spacer(),
          if (provider.state.currentSession != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: provider.state.currentSession!.isSynced
                    ? SolarizedDark.success.withOpacity(0.2)
                    : SolarizedDark.warning.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                provider.state.currentSession!.isSynced ? '✓ Synced' : '◡ Local',
                style: TextStyle(
                  color: provider.state.currentSession!.isSynced
                      ? SolarizedDark.success
                      : SolarizedDark.warning,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBatteryIndicator(TrackingProvider provider) {
    final batteryLevel = provider.state.batteryLevel;
    final isBatteryLow = batteryLevel < 15;
    final isBatteryCritical = batteryLevel < 5;
    
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SolarizedDark.base02,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isBatteryCritical
                ? SolarizedDark.error
                : isBatteryLow
                    ? SolarizedDark.warning
                    : SolarizedDark.base01,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isBatteryCritical
                  ? Icons.battery_alert
                  : isBatteryLow
                      ? Icons.battery_2_bar
                      : Icons.battery_full,
              color: isBatteryCritical
                  ? SolarizedDark.error
                  : isBatteryLow
                      ? SolarizedDark.warning
                      : SolarizedDark.success,
              size: 24,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Battery Level',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SolarizedDark.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: batteryLevel / 100,
                      minHeight: 6,
                      backgroundColor: SolarizedDark.base01.withOpacity(0.3),
                      valueColor: AlwaysStoppedAnimation(
                        isBatteryCritical
                            ? SolarizedDark.error
                            : isBatteryLow
                                ? SolarizedDark.warning
                                : SolarizedDark.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 16),
            Text(
              '$batteryLevel%',
              style: TextStyle(
                color: SolarizedDark.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountersSection(TrackingProvider provider) {
    final session = provider.state.currentSession;
    
    if (session == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.play_circle_outline,
                size: 64,
                color: SolarizedDark.textSecondary,
              ),
              SizedBox(height: 16),
              Text(
                'No Active Session',
                style: TextStyle(
                  color: SolarizedDark.textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Time counter - Large
          _buildLargeCounter(
            title: 'TIME',
            value: session.getFormattedTime(),
          ),
          
          SizedBox(height: 40),
          
          // Distance and Speed row
          Row(
            children: [
              Expanded(
                child: _buildMediumCounter(
                  title: 'DISTANCE',
                  value: '${session.getDistanceKm().toStringAsFixed(2)}',
                  unit: 'km',
                  color: SolarizedDark.cyan,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: _buildMediumCounter(
                  title: 'SPEED',
                  value: '${session.averageSpeed.toStringAsFixed(1)}',
                  unit: 'km/h',
                  color: SolarizedDark.primary,
                ),
              ),
            ],
          ),
          
          SizedBox(height: 16),
          
          // Calories and Pace row
          Row(
            children: [
              Expanded(
                child: _buildMediumCounter(
                  title: 'CALORIES',
                  value: '${session.caloriesBurned.toInt()}',
                  unit: 'kcal',
                  color: SolarizedDark.warning,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: _buildMediumCounter(
                  title: 'PACE',
                  value: session.getPace(),
                  unit: 'min/km',
                  color: SolarizedDark.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLargeCounter({
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: SolarizedDark.base02,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SolarizedDark.base01, width: 1),
        boxShadow: [
          BoxShadow(
            color: SolarizedDark.primary.withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: SolarizedTextStyles.largeCounter,
          ),
          SizedBox(height: 12),
          Text(
            title,
            style: SolarizedTextStyles.largeCounterLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildMediumCounter({
    required String title,
    required String value,
    required String unit,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SolarizedDark.base02,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            unit,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: SolarizedDark.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SolarizedDark.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingControls(TrackingProvider provider) {
    final isTracking = provider.isTracking;
    
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Main start/stop button
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isTracking
                    ? [SolarizedDark.error, SolarizedDark.orange]
                    : [SolarizedDark.success, SolarizedDark.cyan],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: (isTracking ? SolarizedDark.error : SolarizedDark.success)
                      .withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: () {
                if (isTracking) {
                  _showStopConfirm(provider);
                } else {
                  provider.startTracking(
                    widget.userId,
                    widget.deviceId,
                    athleteName: widget.athleteName,
                    coachId: widget.coachId,
                    coachName: widget.coachName,
                    activityType: widget.activityType,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('🎯 Tracking started'),
                      backgroundColor: SolarizedDark.success,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(milliseconds: 1500),
                    ),
                  );
                }
              },
              icon: Icon(
                isTracking ? Icons.stop : Icons.play_arrow,
                size: 28,
              ),
              label: Text(
                isTracking ? 'STOP TRACKING' : 'START TRACKING',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: SolarizedDark.base3,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ),
          
          if (isTracking) ...[
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      provider.pauseTracking();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('⏸️ Tracking paused'),
                          backgroundColor: SolarizedDark.warning,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(milliseconds: 1500),
                        ),
                      );
                    },
                    icon: Icon(Icons.pause, size: 20),
                    label: Text('PAUSE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolarizedDark.warning.withOpacity(0.9),
                      foregroundColor: SolarizedDark.base03,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showStopConfirm(TrackingProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SolarizedDark.base02,
        title: Text(
          'Stop Tracking?',
          style: TextStyle(
            color: SolarizedDark.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Your activity will be saved and synced to the cloud.',
          style: TextStyle(
            color: SolarizedDark.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CANCEL',
              style: TextStyle(
                color: SolarizedDark.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              provider.stopTracking();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('✓ Session saved'),
                  backgroundColor: SolarizedDark.success,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(milliseconds: 1500),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SolarizedDark.error,
            ),
            child: Text(
              'STOP',
              style: TextStyle(
                color: SolarizedDark.base3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getSyncStatusColor(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return SolarizedDark.success;
      case SyncStatus.offline:
        return SolarizedDark.warning;
      case SyncStatus.syncing:
        return SolarizedDark.info;
      case SyncStatus.failed:
        return SolarizedDark.error;
      default:
        return SolarizedDark.textSecondary;
    }
  }

  IconData _getSyncStatusIcon(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return Icons.cloud_done;
      case SyncStatus.offline:
        return Icons.cloud_off;
      case SyncStatus.syncing:
        return Icons.cloud_upload;
      case SyncStatus.failed:
        return Icons.cloud_queue;
      default:
        return Icons.cloud;
    }
  }

  String _getSyncStatusText(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return 'Synced to Cloud';
      case SyncStatus.offline:
        return 'Saving Locally';
      case SyncStatus.syncing:
        return 'Syncing...';
      case SyncStatus.failed:
        return 'Sync Failed';
      default:
        return 'Idle';
    }
  }
}
