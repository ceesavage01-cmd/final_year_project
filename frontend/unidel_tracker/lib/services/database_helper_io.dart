import 'dart:async';
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'unidel_tracker.db');

    return openDatabase(
      path,
      version: 2,
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createTables,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE activity_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT UNIQUE NOT NULL,
        user_id TEXT NOT NULL,
        start_time DATETIME DEFAULT CURRENT_TIMESTAMP,
        end_time DATETIME,
        status TEXT DEFAULT 'active',
        total_distance REAL DEFAULT 0.0,
        total_duration INTEGER DEFAULT 0,
        average_speed REAL DEFAULT 0.0,
        activity_type TEXT DEFAULT 'football',
        athlete_name TEXT,
        coach_id TEXT,
        coach_name TEXT,
        synced_to_cloud INTEGER DEFAULT 0,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE location_points (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        accuracy REAL,
        altitude REAL,
        speed REAL,
        bearing REAL,
        heart_rate INTEGER,
        cadence REAL,
        body_temperature REAL,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        is_within_geofence INTEGER DEFAULT 1,
        synced_to_cloud INTEGER DEFAULT 0,
        FOREIGN KEY (session_id) REFERENCES activity_sessions(session_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        data_type TEXT NOT NULL,
        payload TEXT NOT NULL,
        retry_count INTEGER DEFAULT 0,
        last_attempted DATETIME,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE device_info (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT UNIQUE NOT NULL,
        device_id TEXT NOT NULL,
        device_name TEXT,
        os_version TEXT,
        app_version TEXT,
        last_sync_time DATETIME
      )
    ''');

    await db.execute('''
      CREATE TABLE battery_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id TEXT NOT NULL,
        battery_level INTEGER,
        is_charging INTEGER DEFAULT 0,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (session_id) REFERENCES activity_sessions(session_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_session_id ON location_points(session_id)');
    await db.execute('CREATE INDEX idx_timestamp ON location_points(timestamp)');
    await db.execute('CREATE INDEX idx_synced ON location_points(synced_to_cloud)');
    await db.execute('CREATE INDEX idx_session_status ON activity_sessions(status)');
  }

  Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE activity_sessions ADD COLUMN activity_type TEXT DEFAULT 'football'");
      await db.execute('ALTER TABLE activity_sessions ADD COLUMN athlete_name TEXT');
      await db.execute('ALTER TABLE activity_sessions ADD COLUMN coach_id TEXT');
      await db.execute('ALTER TABLE activity_sessions ADD COLUMN coach_name TEXT');
      await db.execute('ALTER TABLE location_points ADD COLUMN heart_rate INTEGER');
      await db.execute('ALTER TABLE location_points ADD COLUMN cadence REAL');
      await db.execute('ALTER TABLE location_points ADD COLUMN body_temperature REAL');
    }
  }

  Future<String> createSession(
    String userId,
    String deviceId, {
    String? athleteName,
    String? coachId,
    String? coachName,
    String activityType = 'football',
  }) async {
    final db = await database;
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();

    await db.insert('activity_sessions', {
      'session_id': sessionId,
      'user_id': userId,
      'athlete_name': athleteName ?? userId,
      'coach_id': coachId,
      'coach_name': coachName,
      'activity_type': activityType,
      'start_time': DateTime.now().toIso8601String(),
      'status': 'active',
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
    final db = await database;
    await db.insert(
      'activity_sessions',
      {
        'session_id': sessionId,
        'user_id': userId,
        'athlete_name': athleteName ?? userId,
        'coach_id': coachId,
        'coach_name': coachName,
        'activity_type': activityType,
        'start_time': DateTime.now().toIso8601String(),
        'status': 'active',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<Map<String, dynamic>?> getActiveSession(String userId) async {
    final db = await database;
    final result = await db.query(
      'activity_sessions',
      where: 'user_id = ? AND status = ?',
      whereArgs: [userId, 'active'],
      limit: 1,
    );

    return result.isNotEmpty ? result.first : null;
  }

  Future<void> endSession(String sessionId) async {
    final db = await database;
    final points = await db.query(
      'location_points',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );

    if (points.isEmpty) {
      await db.update(
        'activity_sessions',
        {'status': 'completed', 'end_time': DateTime.now().toIso8601String()},
        where: 'session_id = ?',
        whereArgs: [sessionId],
      );
      return;
    }

    double totalDistance = _calculateTotalDistance(points);
    int totalDuration = DateTime.now().difference(
      DateTime.parse(points.first['timestamp'].toString())
    ).inSeconds;
    double avgSpeed = (totalDistance / 1000) / (totalDuration / 3600);

    await db.update(
      'activity_sessions',
      {
        'status': 'completed',
        'end_time': DateTime.now().toIso8601String(),
        'total_distance': totalDistance,
        'total_duration': totalDuration,
        'average_speed': avgSpeed,
      },
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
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
    final db = await database;

    await db.insert('location_points', {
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
    final db = await database;
    return await db.query(
      'location_points',
      where: 'session_id = ? AND synced_to_cloud = 0',
      whereArgs: [sessionId],
    );
  }

  Future<void> markLocationSynced(int locationId) async {
    final db = await database;
    await db.update(
      'location_points',
      {'synced_to_cloud': 1},
      where: 'id = ?',
      whereArgs: [locationId],
    );
  }

  Future<void> markLocationsSynced(List<int> locationIds) async {
    final db = await database;
    for (final locationId in locationIds) {
      await db.update(
        'location_points',
        {'synced_to_cloud': 1},
        where: 'id = ?',
        whereArgs: [locationId],
      );
    }
  }

  Future<void> addToSyncQueue(
    String sessionId,
    String dataType,
    String payload,
  ) async {
    final db = await database;

    await db.insert('sync_queue', {
      'session_id': sessionId,
      'data_type': dataType,
      'payload': payload,
      'retry_count': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingSyncItems() async {
    final db = await database;
    return await db.query(
      'sync_queue',
      orderBy: 'created_at ASC',
      limit: 100,
    );
  }

  Future<void> removeSyncItem(int id) async {
    final db = await database;
    await db.delete(
      'sync_queue',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> incrementSyncRetry(int id) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE sync_queue SET retry_count = retry_count + 1, last_attempted = ? WHERE id = ?',
      [DateTime.now().toIso8601String(), id],
    );
  }

  Future<void> logBatteryLevel(String sessionId, int batteryLevel, bool isCharging) async {
    final db = await database;
    await db.insert('battery_log', {
      'session_id': sessionId,
      'battery_level': batteryLevel,
      'is_charging': isCharging ? 1 : 0,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>> getSessionStats(String sessionId) async {
    final db = await database;

    final session = await db.query(
      'activity_sessions',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );

    if (session.isEmpty) return {};

    final sessionData = session.first;
    final locations = await db.query(
      'location_points',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );

    double totalDistance = _calculateTotalDistance(locations);

    return {
      'sessionId': sessionId,
      'totalDistance': totalDistance,
      'totalDuration': sessionData['total_duration'],
      'averageSpeed': sessionData['average_speed'],
      'pointsCount': locations.length,
      'isSynced': sessionData['synced_to_cloud'] == 1,
    };
  }

  double _calculateTotalDistance(List<Map<String, dynamic>> points) {
    if (points.length < 2) return 0.0;

    double totalDistance = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      final lat1 = (points[i]['latitude'] as num).toDouble();
      final lon1 = (points[i]['longitude'] as num).toDouble();
      final lat2 = (points[i + 1]['latitude'] as num).toDouble();
      final lon2 = (points[i + 1]['longitude'] as num).toDouble();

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

  Future<void> cleanupOldSessions() async {
    final db = await database;
    final thirtyDaysAgo = DateTime.now().subtract(Duration(days: 30));

    await db.delete(
      'activity_sessions',
      where: 'created_at < ? AND status = ?',
      whereArgs: [thirtyDaysAgo.toIso8601String(), 'completed'],
    );
  }
}
