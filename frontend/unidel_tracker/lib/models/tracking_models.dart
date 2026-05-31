// Activity Session model
class ActivitySession {
  final String sessionId;
  final String userId;
  final String athleteName;
  final String? coachId;
  final String? coachName;
  final String activityType;
  final DateTime startTime;
  DateTime? endTime;
  final String status;
  double totalDistance; // meters
  int totalDuration; // seconds
  double averageSpeed; // km/h
  double maxSpeed;
  double caloriesBurned;
  bool isSynced;

  ActivitySession({
    required this.sessionId,
    required this.userId,
    this.athleteName = '',
    this.coachId,
    this.coachName,
    this.activityType = 'football',
    required this.startTime,
    this.endTime,
    this.status = 'active',
    this.totalDistance = 0.0,
    this.totalDuration = 0,
    this.averageSpeed = 0.0,
    this.maxSpeed = 0.0,
    this.caloriesBurned = 0.0,
    this.isSynced = false,
  });

  factory ActivitySession.fromJson(Map<String, dynamic> json) {
    return ActivitySession(
      sessionId: json['session_id'],
      userId: json['user_id'],
      athleteName: json['athlete_name'] ?? json['user_id'] ?? '',
      coachId: json['coach_id'],
      coachName: json['coach_name'],
      activityType: json['activity_type'] ?? 'football',
      startTime: DateTime.parse(json['start_time']),
      endTime: json['end_time'] != null ? DateTime.parse(json['end_time']) : null,
      status: json['status'] ?? 'active',
      totalDistance: (json['total_distance'] ?? 0.0).toDouble(),
      totalDuration: json['total_duration'] ?? 0,
      averageSpeed: (json['average_speed'] ?? 0.0).toDouble(),
      maxSpeed: (json['max_speed'] ?? 0.0).toDouble(),
      caloriesBurned: (json['calories_burned'] ?? 0.0).toDouble(),
      isSynced: json['synced_to_cloud'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'session_id': sessionId,
    'user_id': userId,
    'athlete_name': athleteName,
    'coach_id': coachId,
    'coach_name': coachName,
    'activity_type': activityType,
    'start_time': startTime.toIso8601String(),
    'end_time': endTime?.toIso8601String(),
    'status': status,
    'total_distance': totalDistance,
    'total_duration': totalDuration,
    'average_speed': averageSpeed,
    'max_speed': maxSpeed,
    'calories_burned': caloriesBurned,
  };

  // Get formatted time
  String getFormattedTime() {
    final hours = totalDuration ~/ 3600;
    final minutes = (totalDuration % 3600) ~/ 60;
    final seconds = totalDuration % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  // Get distance in km
  double getDistanceKm() => totalDistance / 1000;

  // Get pace (min/km)
  String getPace() {
    if (totalDistance == 0 || totalDuration == 0) return '0:00';
    final paceSeconds = (totalDuration / (totalDistance / 1000)).toInt();
    final minutes = paceSeconds ~/ 60;
    final seconds = paceSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}


// Location Point model
class LocationPoint {
  final int id;
  final String sessionId;
  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? altitude;
  final double? speed;
  final double? bearing;
  final int? heartRate;
  final double? cadence;
  final double? bodyTemperature;
  final DateTime timestamp;
  final bool isWithinGeofence;
  final bool syncedToCloud;

  LocationPoint({
    required this.id,
    required this.sessionId,
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.altitude,
    this.speed,
    this.bearing,
    this.heartRate,
    this.cadence,
    this.bodyTemperature,
    required this.timestamp,
    this.isWithinGeofence = true,
    this.syncedToCloud = false,
  });

  factory LocationPoint.fromDatabaseMap(Map<String, dynamic> map) {
    return LocationPoint(
      id: map['id'] as int,
      sessionId: map['session_id'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      accuracy: (map['accuracy'] as num?)?.toDouble(),
      altitude: (map['altitude'] as num?)?.toDouble(),
      speed: (map['speed'] as num?)?.toDouble(),
      bearing: (map['bearing'] as num?)?.toDouble(),
      heartRate: map['heart_rate'] as int?,
      cadence: (map['cadence'] as num?)?.toDouble(),
      bodyTemperature: (map['body_temperature'] as num?)?.toDouble(),
      timestamp: DateTime.parse(map['timestamp'] as String),
      isWithinGeofence: (map['is_within_geofence'] ?? 1) == 1,
      syncedToCloud: (map['synced_to_cloud'] ?? 0) == 1,
    );
  }
}


// Sync Status enum
enum SyncStatus {
  idle,      // Not syncing
  syncing,   // Currently syncing
  synced,    // Successfully synced
  failed,    // Sync failed
  offline,   // No internet connection
}


// TrackingState model
class TrackingState {
  final bool isTracking;
  final ActivitySession? currentSession;
  final SyncStatus syncStatus;
  final int pendingPoints;
  final int syncedPoints;
  final int batteryLevel;
  final bool hasInternet;

  TrackingState({
    this.isTracking = false,
    this.currentSession,
    this.syncStatus = SyncStatus.idle,
    this.pendingPoints = 0,
    this.syncedPoints = 0,
    this.batteryLevel = 100,
    this.hasInternet = true,
  });

  TrackingState copyWith({
    bool? isTracking,
    ActivitySession? currentSession,
    SyncStatus? syncStatus,
    int? pendingPoints,
    int? syncedPoints,
    int? batteryLevel,
    bool? hasInternet,
  }) {
    return TrackingState(
      isTracking: isTracking ?? this.isTracking,
      currentSession: currentSession ?? this.currentSession,
      syncStatus: syncStatus ?? this.syncStatus,
      pendingPoints: pendingPoints ?? this.pendingPoints,
      syncedPoints: syncedPoints ?? this.syncedPoints,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      hasInternet: hasInternet ?? this.hasInternet,
    );
  }
}
