-- UNIDEL Activity Tracker - SQLite Local Database Schema
-- Mobile (Flutter) Local Cache

CREATE TABLE IF NOT EXISTS activity_sessions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id TEXT UNIQUE NOT NULL,
    user_id TEXT NOT NULL,
    start_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    end_time DATETIME,
    status TEXT DEFAULT 'active', -- active, paused, completed, synced
    total_distance REAL DEFAULT 0.0, -- meters
    total_duration INTEGER DEFAULT 0, -- seconds
    average_speed REAL DEFAULT 0.0, -- km/h
    synced_to_cloud INTEGER DEFAULT 0, -- 0=pending, 1=synced
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS location_points (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    accuracy REAL,
    altitude REAL,
    speed REAL,
    bearing REAL,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_within_geofence INTEGER DEFAULT 1,
    synced_to_cloud INTEGER DEFAULT 0, -- 0=pending, 1=synced
    FOREIGN KEY (session_id) REFERENCES activity_sessions(session_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS sync_queue (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id TEXT NOT NULL,
    data_type TEXT NOT NULL, -- 'session', 'location'
    payload TEXT NOT NULL, -- JSON
    retry_count INTEGER DEFAULT 0,
    last_attempted DATETIME,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS device_info (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id TEXT UNIQUE NOT NULL,
    device_id TEXT NOT NULL,
    device_name TEXT,
    os_version TEXT,
    app_version TEXT,
    last_sync_time DATETIME
);

CREATE TABLE IF NOT EXISTS battery_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    session_id TEXT NOT NULL,
    battery_level INTEGER,
    is_charging INTEGER DEFAULT 0,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (session_id) REFERENCES activity_sessions(session_id) ON DELETE CASCADE
);

-- Indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_session_id ON location_points(session_id);
CREATE INDEX IF NOT EXISTS idx_timestamp ON location_points(timestamp);
CREATE INDEX IF NOT EXISTS idx_synced ON location_points(synced_to_cloud);
CREATE INDEX IF NOT EXISTS idx_session_status ON activity_sessions(status);
CREATE INDEX IF NOT EXISTS idx_user_id ON activity_sessions(user_id);
