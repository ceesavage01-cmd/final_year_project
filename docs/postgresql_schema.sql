-- UNIDEL Activity Tracker - PostgreSQL Backend Schema
-- Backend activity storage & aggregation

CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    user_id UUID UNIQUE NOT NULL DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    department VARCHAR(100),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activity_sessions (
    id SERIAL PRIMARY KEY,
    session_id UUID UNIQUE NOT NULL DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    start_time TIMESTAMP NOT NULL DEFAULT NOW(),
    end_time TIMESTAMP,
    status VARCHAR(20) DEFAULT 'active', -- active, paused, completed
    total_distance FLOAT DEFAULT 0.0, -- meters
    total_duration INTEGER DEFAULT 0, -- seconds
    average_speed FLOAT DEFAULT 0.0, -- km/h
    max_speed FLOAT DEFAULT 0.0,
    calories_burned FLOAT DEFAULT 0.0,
    activity_type VARCHAR(50) DEFAULT 'running', -- running, walking, cycling
    device_id VARCHAR(100),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS location_telemetry (
    id SERIAL PRIMARY KEY,
    session_id UUID NOT NULL REFERENCES activity_sessions(session_id) ON DELETE CASCADE,
    latitude FLOAT NOT NULL,
    longitude FLOAT NOT NULL,
    accuracy FLOAT,
    altitude FLOAT,
    speed FLOAT,
    bearing FLOAT,
    is_within_geofence BOOLEAN DEFAULT TRUE,
    timestamp TIMESTAMP NOT NULL,
    received_at TIMESTAMP DEFAULT NOW(),
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activity_stats (
    id SERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    total_distance FLOAT DEFAULT 0.0, -- meters
    total_duration INTEGER DEFAULT 0, -- seconds
    session_count INTEGER DEFAULT 0,
    average_speed FLOAT DEFAULT 0.0,
    calories_burned FLOAT DEFAULT 0.0,
    unique_constraint(user_id, date)
);

-- GEOFENCE: UNIDEL Sports Complex bounding polygon
-- Approximate bounds: 
-- NW: (6.1940, 5.6700) - Top-left
-- NE: (6.2050, 5.6700) - Top-right  
-- SE: (6.2050, 5.6600) - Bottom-right
-- SW: (6.1940, 5.6600) - Bottom-left

CREATE TABLE IF NOT EXISTS geofence_zones (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    geom POLYGON NOT NULL, -- You'd use PostGIS for this: GEOMETRY(Point, 4326)
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS admin_activity_log (
    id SERIAL PRIMARY KEY,
    admin_id UUID REFERENCES users(user_id),
    action VARCHAR(100) NOT NULL,
    details TEXT,
    timestamp TIMESTAMP DEFAULT NOW()
);

-- Indexes for optimal query performance
CREATE INDEX IF NOT EXISTS idx_session_user ON activity_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_session_status ON activity_sessions(status);
CREATE INDEX IF NOT EXISTS idx_telemetry_session ON location_telemetry(session_id);
CREATE INDEX IF NOT EXISTS idx_telemetry_timestamp ON location_telemetry(timestamp);
CREATE INDEX IF NOT EXISTS idx_stats_user_date ON activity_stats(user_id, date);

-- PostGIS Extension (optional, for advanced geospatial queries)
-- CREATE EXTENSION IF NOT EXISTS postgis;
-- ALTER TABLE location_telemetry ADD COLUMN geom GEOMETRY(Point, 4326);
-- CREATE INDEX idx_geom ON location_telemetry USING GIST(geom);
