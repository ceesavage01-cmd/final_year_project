from flask import Flask, request, jsonify, render_template, session, redirect, url_for
from flask_sqlalchemy import SQLAlchemy
from flask_socketio import SocketIO, emit, join_room, leave_room
from datetime import datetime, timedelta, timezone
import json
import os
import uuid
import threading
import socket
from dotenv import load_dotenv
import math
import sys
from collections import deque
import importlib.util
from werkzeug.middleware.proxy_fix import ProxyFix
from sqlalchemy import inspect

# Force PyInstaller to include the threading WebSocket driver used by the
# portable client executable.
import engineio.async_drivers.threading  # noqa: F401
import engineio.async_drivers._websocket_wsgi  # noqa: F401

try:
    import paho.mqtt.client as mqtt
except Exception:
    mqtt = None

load_dotenv()

APP_ENV = os.getenv('APP_ENV', 'development').lower()
IS_PRODUCTION = APP_ENV == 'production'

# Initialize Flask app with correct template and static paths
app = Flask(__name__, 
    template_folder=os.path.join(os.path.dirname(__file__), 'templates'),
    static_folder=os.path.join(os.path.dirname(__file__), 'static'),
    static_url_path='/static'
)

DATABASE_URL = os.getenv('DATABASE_URL')
if not DATABASE_URL:
    database_path = os.path.join(os.path.dirname(__file__), 'instance', 'unidel_tracker.db')
    DATABASE_URL = f'sqlite:///{database_path}'

if DATABASE_URL.startswith('postgresql'):
    psycopg2_available = importlib.util.find_spec('psycopg2') is not None
    if not psycopg2_available:
        exc = ModuleNotFoundError('psycopg2')
        if IS_PRODUCTION:
            raise RuntimeError('psycopg2 is required for PostgreSQL in production') from exc
        database_path = os.path.join(os.path.dirname(__file__), 'instance', 'unidel_tracker.db')
        DATABASE_URL = f'sqlite:///{database_path}'

secret_key = os.getenv('SECRET_KEY')
if IS_PRODUCTION and not secret_key:
    raise RuntimeError('SECRET_KEY must be set when APP_ENV=production')

app.config['SQLALCHEMY_DATABASE_URI'] = DATABASE_URL
app.config['SECRET_KEY'] = secret_key or 'local-dev-key-change-me'
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
app.config['PREFERRED_URL_SCHEME'] = 'https' if IS_PRODUCTION else 'http'
app.config['SESSION_COOKIE_HTTPONLY'] = True
app.config['SESSION_COOKIE_SAMESITE'] = 'Lax'
app.config['SESSION_COOKIE_SECURE'] = IS_PRODUCTION
app.config['MAX_CONTENT_LENGTH'] = int(os.getenv('MAX_CONTENT_LENGTH_BYTES', str(2 * 1024 * 1024)))
app.config['TEMPLATES_AUTO_RELOAD'] = not IS_PRODUCTION

if IS_PRODUCTION:
    app.config['SESSION_REFRESH_EACH_REQUEST'] = False
    app.config['SEND_FILE_MAX_AGE_DEFAULT'] = 3600

if not DATABASE_URL.startswith('sqlite'):
    app.config['SQLALCHEMY_ENGINE_OPTIONS'] = {
        'pool_pre_ping': True,
        'pool_recycle': 300,
    }

app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1, x_proto=1, x_host=1)

_origins_env = os.getenv('CORS_ALLOWED_ORIGINS', '')
if _origins_env:
    cors_allowed_origins = [o.strip() for o in _origins_env.split(',') if o.strip()]
else:
    cors_allowed_origins = '*' if not IS_PRODUCTION else []

API_AUTH_ENABLED = os.getenv('API_AUTH_ENABLED', 'false').lower() == 'true'
API_AUTH_KEY = os.getenv('API_AUTH_KEY', '')
ADMIN_USERNAME = os.getenv('ADMIN_USERNAME', 'admin')
ADMIN_PASSWORD = os.getenv('ADMIN_PASSWORD', 'admin123')

MQTT_ENABLED = os.getenv('MQTT_ENABLED', 'false').lower() == 'true'
MQTT_BROKER_HOST = os.getenv('MQTT_BROKER_HOST', '127.0.0.1')
MQTT_BROKER_PORT = int(os.getenv('MQTT_BROKER_PORT', '1883'))
MQTT_TOPIC = os.getenv('MQTT_TOPIC', 'unidel/telemetry')
MQTT_USERNAME = os.getenv('MQTT_USERNAME', '')
MQTT_PASSWORD = os.getenv('MQTT_PASSWORD', '')
MQTT_CLIENT_ID = os.getenv('MQTT_CLIENT_ID', f'unidel-backend-{uuid.uuid4().hex[:6]}')
MQTT_TLS = os.getenv('MQTT_TLS', 'false').lower() == 'true'
MQTT_QOS = int(os.getenv('MQTT_QOS', '1'))


def _is_api_authorized() -> bool:
    if not API_AUTH_ENABLED:
        return True
    if not API_AUTH_KEY:
        return False
    incoming_key = request.headers.get('X-API-Key', '')
    return incoming_key == API_AUTH_KEY


def _is_admin_authenticated() -> bool:
    return session.get('admin_authenticated') is True


def _require_admin_auth():
    if _is_admin_authenticated():
        return None
    return redirect(url_for('admin_login', next=request.path))

db = SQLAlchemy(app)
socketio_async_mode = os.getenv('SOCKETIO_ASYNC_MODE')
if getattr(sys, 'frozen', False):
    socketio_async_mode = 'threading'
elif not socketio_async_mode and sys.version_info >= (3, 14):
    socketio_async_mode = 'threading'

socketio_options = {'cors_allowed_origins': cors_allowed_origins}
if socketio_async_mode:
    socketio_options['async_mode'] = socketio_async_mode

socketio = SocketIO(app, **socketio_options)

_background_started = False
_background_lock = threading.Lock()
_mqtt_client = None


def utcnow() -> datetime:
    """Return naive UTC datetime for compatibility with current DB schema."""
    return datetime.now(timezone.utc).replace(tzinfo=None)


def _get_local_addresses() -> list[str]:
    addresses = set()
    try:
        host_name = socket.gethostname()
        for info in socket.getaddrinfo(host_name, None):
            address = info[4][0]
            if address and address not in ('127.0.0.1', '::1'):
                addresses.add(address)
    except Exception:
        pass
    return sorted(addresses)


# ========== PRESENTATION SIMULATION STATE ==========
_simulation_state = {
    'sport_mode': 'Athletics',
}

_simulation_series = deque([63, 66, 69, 71, 70, 73, 74, 72, 75, 77, 78, 79], maxlen=24)

_presentation_runtime = {
    'tracking_active': False,
    'paused': False,
    'session_id': None,
    'sport_mode': 'Football',
    'operator': 'System Operator',
}


def _ensure_presentation_user() -> str:
    """Create a deterministic operator account if it doesn't exist."""
    user_id = 'unidel-operator'
    existing = User.query.filter_by(user_id=user_id).first()
    if existing:
        return user_id

    user = User(
        user_id=user_id,
        email='operator@unidel.edu.ng',
        full_name='UNIDEL System Operator',
        department='Sports Science',
    )
    db.session.add(user)
    db.session.commit()
    return user_id

# ========== DATABASE MODELS ==========
class User(db.Model):
    __tablename__ = 'users'
    
    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.String(50), unique=True, nullable=False, index=True)
    email = db.Column(db.String(255), unique=True, nullable=False)
    full_name = db.Column(db.String(255), nullable=False)
    department = db.Column(db.String(100))
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)
    
    sessions = db.relationship('ActivitySession', backref='user', lazy=True, cascade='all, delete-orphan')
    stats = db.relationship('ActivityStats', backref='user', lazy=True, cascade='all, delete-orphan')


class AthleteProfile(db.Model):
    __tablename__ = 'athlete_profiles'

    id = db.Column(db.Integer, primary_key=True)
    athlete_id = db.Column(db.String(50), unique=True, nullable=False, index=True)
    athlete_name = db.Column(db.String(255), nullable=False)
    coach_id = db.Column(db.String(50), index=True)
    coach_name = db.Column(db.String(255))
    sport = db.Column(db.String(50), default='football')
    device_id = db.Column(db.String(100))
    wearable_enabled = db.Column(db.Boolean, default=False)
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)

    def to_dict(self):
        return {
            'athlete_id': self.athlete_id,
            'athlete_name': self.athlete_name,
            'coach_id': self.coach_id,
            'coach_name': self.coach_name,
            'sport': self.sport,
            'device_id': self.device_id,
            'wearable_enabled': bool(self.wearable_enabled),
        }


class ActivitySession(db.Model):
    __tablename__ = 'activity_sessions'
    
    id = db.Column(db.Integer, primary_key=True)
    session_id = db.Column(db.String(100), unique=True, nullable=False, index=True)
    user_id = db.Column(db.String(50), db.ForeignKey('users.user_id'), nullable=False)
    start_time = db.Column(db.DateTime, default=utcnow)
    end_time = db.Column(db.DateTime)
    status = db.Column(db.String(20), default='active', index=True)
    total_distance = db.Column(db.Float, default=0.0)  # meters
    total_duration = db.Column(db.Integer, default=0)  # seconds
    average_speed = db.Column(db.Float, default=0.0)  # km/h
    max_speed = db.Column(db.Float, default=0.0)
    calories_burned = db.Column(db.Float, default=0.0)
    activity_type = db.Column(db.String(50), default='running')
    device_id = db.Column(db.String(100))
    athlete_name = db.Column(db.String(255))
    coach_id = db.Column(db.String(50), index=True)
    coach_name = db.Column(db.String(255))
    created_at = db.Column(db.DateTime, default=utcnow)
    updated_at = db.Column(db.DateTime, default=utcnow, onupdate=utcnow)
    
    telemetry = db.relationship('LocationTelemetry', backref='session', lazy=True, cascade='all, delete-orphan')

    def to_dict(self):
        return {
            'session_id': self.session_id,
            'user_id': self.user_id,
            'start_time': self.start_time.isoformat(),
            'end_time': self.end_time.isoformat() if self.end_time else None,
            'status': self.status,
            'total_distance': round(self.total_distance, 2),
            'total_duration': self.total_duration,
            'average_speed': round(self.average_speed, 2),
            'max_speed': round(self.max_speed, 2),
            'calories_burned': round(self.calories_burned, 2),
            'activity_type': self.activity_type,
            'device_id': self.device_id,
            'athlete_name': self.athlete_name,
            'coach_id': self.coach_id,
            'coach_name': self.coach_name,
        }


class LocationTelemetry(db.Model):
    __tablename__ = 'location_telemetry'
    
    id = db.Column(db.Integer, primary_key=True)
    session_id = db.Column(db.String(100), db.ForeignKey('activity_sessions.session_id'), nullable=False, index=True)
    latitude = db.Column(db.Float, nullable=False)
    longitude = db.Column(db.Float, nullable=False)
    accuracy = db.Column(db.Float)
    altitude = db.Column(db.Float)
    speed = db.Column(db.Float)
    bearing = db.Column(db.Float)
    heart_rate = db.Column(db.Integer)
    cadence = db.Column(db.Float)
    body_temperature = db.Column(db.Float)
    is_within_geofence = db.Column(db.Boolean, default=True, index=True)
    timestamp = db.Column(db.DateTime, nullable=False, index=True)
    received_at = db.Column(db.DateTime, default=utcnow)
    created_at = db.Column(db.DateTime, default=utcnow)

    def to_dict(self):
        return {
            'latitude': self.latitude,
            'longitude': self.longitude,
            'accuracy': self.accuracy,
            'speed': self.speed,
            'heart_rate': self.heart_rate,
            'cadence': self.cadence,
            'body_temperature': self.body_temperature,
            'timestamp': self.timestamp.isoformat(),
            'is_within_geofence': self.is_within_geofence,
        }


class ActivityStats(db.Model):
    __tablename__ = 'activity_stats'
    
    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.String(50), db.ForeignKey('users.user_id'), nullable=False)
    date = db.Column(db.Date, default=utcnow, index=True)
    total_distance = db.Column(db.Float, default=0.0)
    total_duration = db.Column(db.Integer, default=0)
    session_count = db.Column(db.Integer, default=0)
    average_speed = db.Column(db.Float, default=0.0)
    calories_burned = db.Column(db.Float, default=0.0)


def _ensure_runtime_schema():
    if not DATABASE_URL.startswith('sqlite'):
        return

    required_columns = {
        'activity_sessions': {
            'athlete_name': 'VARCHAR(255)',
            'coach_id': 'VARCHAR(50)',
            'coach_name': 'VARCHAR(255)',
        },
        'location_telemetry': {
            'heart_rate': 'INTEGER',
            'cadence': 'FLOAT',
            'body_temperature': 'FLOAT',
        },
    }

    inspector = inspect(db.engine)
    with db.engine.begin() as connection:
        for table_name, columns in required_columns.items():
            if not inspector.has_table(table_name):
                continue

            existing_columns = {
                row[1] for row in connection.exec_driver_sql(f'PRAGMA table_info({table_name})').fetchall()
            }
            for column_name, column_type in columns.items():
                if column_name in existing_columns:
                    continue
                connection.exec_driver_sql(
                    f'ALTER TABLE {table_name} ADD COLUMN {column_name} {column_type}'
                )


def _upsert_athlete_profile(
    athlete_id: str,
    athlete_name: str | None,
    coach_id: str | None,
    coach_name: str | None,
    sport: str,
    device_id: str | None,
    wearable_enabled: bool,
) -> AthleteProfile:
    profile = AthleteProfile.query.filter_by(athlete_id=athlete_id).first()
    if profile is None:
        profile = AthleteProfile(
            athlete_id=athlete_id,
            athlete_name=athlete_name or athlete_id,
        )
        db.session.add(profile)

    profile.athlete_name = athlete_name or profile.athlete_name or athlete_id
    profile.coach_id = coach_id or profile.coach_id
    profile.coach_name = coach_name or profile.coach_name
    profile.sport = sport or profile.sport or 'football'
    profile.device_id = device_id or profile.device_id
    profile.wearable_enabled = wearable_enabled or bool(profile.wearable_enabled)
    return profile


# ========== HAVERSINE FORMULA & GEOFENCE ==========
class GeoCalculator:
    """Haversine formula for distance calculation"""
    
    EARTH_RADIUS = 6371000  # meters
    
    # UNIDEL Sports Complex bounds (Agbor)
    GEOFENCE_POLYGON = [
        {'lat': 5.6700, 'lon': 6.1940},  # NW
        {'lat': 5.6700, 'lon': 6.2050},  # NE
        {'lat': 5.6600, 'lon': 6.2050},  # SE
        {'lat': 5.6600, 'lon': 6.1940},  # SW
    ]

    @staticmethod
    def haversine_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
        """
        Calculate distance between two points using Haversine formula.
        d = R * 2 * atan2(sqrt(a), sqrt(1-a))
        
        Args:
            lat1, lon1: First point (decimal degrees)
            lat2, lon2: Second point (decimal degrees)
        
        Returns:
            Distance in meters
        """
        # Convert to radians
        lat1_rad = math.radians(lat1)
        lon1_rad = math.radians(lon1)
        lat2_rad = math.radians(lat2)
        lon2_rad = math.radians(lon2)
        
        # Differences
        dlat = lat2_rad - lat1_rad
        dlon = lon2_rad - lon1_rad
        
        # Haversine formula
        a = math.sin(dlat / 2) ** 2 + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(dlon / 2) ** 2
        c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
        distance = GeoCalculator.EARTH_RADIUS * c
        
        return distance

    @staticmethod
    def point_in_polygon(lat: float, lon: float) -> bool:
        """
        Check if point is within UNIDEL Sports Complex geofence using ray casting.
        
        Args:
            lat: Latitude (decimal degrees)
            lon: Longitude (decimal degrees)
        
        Returns:
            True if point is within geofence, False otherwise
        """
        polygon = GeoCalculator.GEOFENCE_POLYGON
        n = len(polygon)
        inside = False
        
        p1_lat = polygon[0]['lat']
        p1_lon = polygon[0]['lon']
        
        for i in range(1, n + 1):
            p2_lat = polygon[i % n]['lat']
            p2_lon = polygon[i % n]['lon']
            
            if lat > min(p1_lat, p2_lat):
                if lat <= max(p1_lat, p2_lat):
                    if lon <= max(p1_lon, p2_lon):
                        if p1_lat != p2_lat:
                            xinters = (lat - p1_lat) * (p2_lon - p1_lon) / (p2_lat - p1_lat) + p1_lon
                        if p1_lon == p2_lon or lon <= xinters:
                            inside = not inside
            
            p1_lat = p2_lat
            p1_lon = p2_lon
        
        return inside

    @staticmethod
    def calculate_session_stats(session_id: str) -> dict:
        """Calculate comprehensive statistics for a session"""
        session = ActivitySession.query.filter_by(session_id=session_id).first()
        if not session:
            return {}
        
        telemetry = LocationTelemetry.query.filter_by(session_id=session_id).order_by(
            LocationTelemetry.timestamp
        ).all()
        
        if len(telemetry) < 2:
            return {
                'total_distance': 0,
                'average_speed': 0,
                'max_speed': 0,
                'calories_burned': 0,
            }
        
        # Calculate cumulative distance using Haversine
        total_distance = 0
        max_speed = 0
        
        for i in range(len(telemetry) - 1):
            distance = GeoCalculator.haversine_distance(
                telemetry[i].latitude,
                telemetry[i].longitude,
                telemetry[i + 1].latitude,
                telemetry[i + 1].longitude,
            )
            total_distance += distance
            
            if telemetry[i].speed and telemetry[i].speed > max_speed:
                max_speed = telemetry[i].speed
        
        # Calculate duration
        duration_seconds = (telemetry[-1].timestamp - telemetry[0].timestamp).total_seconds()
        duration_hours = duration_seconds / 3600 if duration_seconds > 0 else 0
        
        # Calculate speed (km/h)
        total_distance_km = total_distance / 1000
        average_speed = total_distance_km / duration_hours if duration_hours > 0 else 0
        
        # Estimate calories (simplified: weight * distance * 1.036)
        # Assuming 70kg person
        calories_burned = 70 * (total_distance / 1000) * 1.036
        
        return {
            'total_distance': round(total_distance, 2),
            'average_speed': round(average_speed, 2),
            'max_speed': round(max_speed, 2),
            'calories_burned': round(calories_burned, 2),
        }


def _parse_client_timestamp(value: str) -> datetime | None:
    try:
        return datetime.fromisoformat(value.replace('Z', '+00:00'))
    except Exception:
        return None


def _is_valid_telemetry(latitude: float, longitude: float, speed: float | None, accuracy: float | None) -> bool:
    if latitude < -90 or latitude > 90 or longitude < -180 or longitude > 180:
        return False
    if speed is not None and (speed < 0 or speed > 22):
        return False
    if accuracy is not None and accuracy > 150:
        return False
    return True


def _coerce_heart_rate(value) -> int | None:
    if value in (None, ''):
        return None
    try:
        parsed = int(value)
    except (TypeError, ValueError):
        return None
    return parsed if 30 <= parsed <= 240 else None


def _coerce_float(value) -> float | None:
    if value in (None, ''):
        return None
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def _expire_stale_sessions() -> int:
    stale_after_seconds = int(os.getenv('STALE_SESSION_SECONDS', '300'))
    if stale_after_seconds <= 0:
        return 0

    threshold = utcnow() - timedelta(seconds=stale_after_seconds)
    active_sessions = ActivitySession.query.filter(
        ActivitySession.status.in_(['active', 'paused'])
    ).all()

    expired = 0
    for active_session in active_sessions:
        latest_point = LocationTelemetry.query.filter_by(session_id=active_session.session_id).order_by(
            LocationTelemetry.timestamp.desc()
        ).first()

        heartbeat_time = latest_point.timestamp if latest_point else (active_session.updated_at or active_session.start_time)
        if heartbeat_time is None or heartbeat_time > threshold:
            continue

        stats = GeoCalculator.calculate_session_stats(active_session.session_id)
        active_session.status = 'completed'
        active_session.end_time = utcnow()
        active_session.total_distance = stats.get('total_distance', 0)
        active_session.average_speed = stats.get('average_speed', 0)
        active_session.max_speed = stats.get('max_speed', 0)
        active_session.calories_burned = stats.get('calories_burned', 0)
        expired += 1

    if expired:
        db.session.commit()
    return expired


def _ensure_user_and_profile(
    athlete_id: str,
    athlete_name: str,
    coach_id: str | None,
    coach_name: str | None,
    sport: str,
    device_id: str,
    wearable_enabled: bool,
):
    existing_user = User.query.filter_by(user_id=athlete_id).first()
    if not existing_user:
        safe_user = ''.join(ch for ch in athlete_id if ch.isalnum() or ch in ('-', '_')) or 'athlete'
        user = User(
            user_id=athlete_id,
            email=f'{safe_user}@unidel.local',
            full_name=athlete_name,
            department='Sports Science',
        )
        db.session.add(user)
    else:
        existing_user.full_name = athlete_name or existing_user.full_name

    _upsert_athlete_profile(
        athlete_id=athlete_id,
        athlete_name=athlete_name,
        coach_id=coach_id,
        coach_name=coach_name,
        sport=sport,
        device_id=device_id,
        wearable_enabled=wearable_enabled,
    )


def _get_or_create_active_session(
    athlete_id: str,
    athlete_name: str,
    coach_id: str | None,
    coach_name: str | None,
    sport: str,
    device_id: str,
    wearable_enabled: bool,
):
    active_session = ActivitySession.query.filter_by(
        user_id=athlete_id,
        device_id=device_id,
        activity_type=sport,
        status='active',
    ).order_by(ActivitySession.start_time.desc()).first()
    if active_session:
        return active_session, False

    _ensure_user_and_profile(
        athlete_id=athlete_id,
        athlete_name=athlete_name,
        coach_id=coach_id,
        coach_name=coach_name,
        sport=sport,
        device_id=device_id,
        wearable_enabled=wearable_enabled,
    )

    session_id = f"{athlete_id}_{utcnow().timestamp()}"
    active_session = ActivitySession(
        session_id=session_id,
        user_id=athlete_id,
        device_id=device_id,
        status='active',
        activity_type=sport,
        athlete_name=athlete_name,
        coach_id=coach_id,
        coach_name=coach_name,
    )
    db.session.add(active_session)
    db.session.flush()
    return active_session, True


def _process_telemetry_batch(session_obj: ActivitySession, locations: list):
    session_id = session_obj.session_id
    processed_count = 0
    rejected_count = 0
    accepted_updates = []

    for loc in locations:
        latitude = loc.get('latitude')
        longitude = loc.get('longitude')
        speed = loc.get('speed')
        accuracy = loc.get('accuracy')
        heart_rate = _coerce_heart_rate(loc.get('heart_rate'))
        cadence = _coerce_float(loc.get('cadence'))
        body_temperature = _coerce_float(loc.get('body_temperature'))
        client_timestamp = _parse_client_timestamp(loc.get('timestamp', ''))

        if client_timestamp is None:
            # IoT senders may omit timestamp; fall back to server receive time.
            client_timestamp = utcnow()

        if latitude is None or longitude is None:
            rejected_count += 1
            continue

        if not _is_valid_telemetry(latitude, longitude, speed, accuracy):
            rejected_count += 1
            continue

        is_within_geofence = GeoCalculator.point_in_polygon(latitude, longitude)
        if not is_within_geofence:
            rejected_count += 1
            continue

        telemetry = LocationTelemetry(
            session_id=session_id,
            latitude=latitude,
            longitude=longitude,
            accuracy=accuracy,
            altitude=loc.get('altitude'),
            speed=speed,
            bearing=loc.get('bearing'),
            heart_rate=heart_rate,
            cadence=cadence,
            body_temperature=body_temperature,
            timestamp=client_timestamp,
            is_within_geofence=True,
        )

        db.session.add(telemetry)
        processed_count += 1
        accepted_updates.append({
            'session_id': session_id,
            'user_id': session_obj.user_id,
            'athlete_name': session_obj.athlete_name or session_obj.user_id,
            'coach_id': session_obj.coach_id,
            'coach_name': session_obj.coach_name,
            'sport': session_obj.activity_type,
            'latitude': latitude,
            'longitude': longitude,
            'speed': float(speed or 0.0),
            'accuracy': accuracy,
            'heart_rate': heart_rate,
            'cadence': cadence,
            'body_temperature': body_temperature,
            'timestamp': client_timestamp.isoformat(),
            'location_count': 1,
        })

    db.session.commit()
    for update in accepted_updates:
        broadcast_location_update(session_id, update)

    return {
        'processed': processed_count,
        'rejected': rejected_count,
    }


def _ingest_device_payload(payload: dict, source: str = 'api') -> dict:
    athlete_id = (payload.get('athlete_id') or payload.get('user_id') or '').strip()
    athlete_name = (payload.get('athlete_name') or athlete_id).strip()
    device_id = (payload.get('device_id') or '').strip()
    sport = (payload.get('sport') or payload.get('activity_type') or 'football').strip().lower()
    coach_id = (payload.get('coach_id') or '').strip() or None
    coach_name = (payload.get('coach_name') or '').strip() or None
    wearable_enabled = bool(payload.get('wearable_enabled'))
    locations = payload.get('locations') or []
    explicit_session_id = (payload.get('session_id') or '').strip() or None

    if not athlete_id or not device_id:
        raise ValueError('athlete_id and device_id are required')
    if not isinstance(locations, list) or len(locations) == 0:
        raise ValueError('locations must be a non-empty list')

    created_session = False
    if explicit_session_id:
        session_obj = ActivitySession.query.filter_by(session_id=explicit_session_id).first()
        if not session_obj:
            raise ValueError('session_id not found')
    else:
        session_obj, created_session = _get_or_create_active_session(
            athlete_id=athlete_id,
            athlete_name=athlete_name,
            coach_id=coach_id,
            coach_name=coach_name,
            sport=sport,
            device_id=device_id,
            wearable_enabled=wearable_enabled,
        )

    result = _process_telemetry_batch(session_obj, locations)
    result.update({
        'session_id': session_obj.session_id,
        'created_session': created_session,
        'source': source,
    })
    return result


def _on_mqtt_connect(client, _userdata, _flags, rc):
    if rc == 0:
        client.subscribe(MQTT_TOPIC, qos=MQTT_QOS)
        print(f'MQTT connected; subscribed to {MQTT_TOPIC}')
    else:
        print(f'MQTT connection failed with rc={rc}')


def _on_mqtt_message(_client, _userdata, msg):
    try:
        payload_text = msg.payload.decode('utf-8')
        payload = json.loads(payload_text)
        with app.app_context():
            _ingest_device_payload(payload, source='mqtt')
    except Exception as exc:
        print(f'MQTT ingest error: {exc}')


def _start_mqtt_ingestion():
    global _mqtt_client

    if not MQTT_ENABLED:
        return
    if mqtt is None:
        print('MQTT is enabled but paho-mqtt is not installed')
        return

    client = mqtt.Client(client_id=MQTT_CLIENT_ID)
    if MQTT_USERNAME:
        client.username_pw_set(MQTT_USERNAME, MQTT_PASSWORD or None)
    if MQTT_TLS:
        client.tls_set()

    client.on_connect = _on_mqtt_connect
    client.on_message = _on_mqtt_message
    try:
        client.connect(MQTT_BROKER_HOST, MQTT_BROKER_PORT, keepalive=60)
    except Exception as exc:
        # Keep the API available even if MQTT transport is temporarily unavailable.
        print(f'MQTT connect error ({MQTT_BROKER_HOST}:{MQTT_BROKER_PORT}): {exc}')
        return

    client.loop_start()
    _mqtt_client = client


def _ensure_background_services_started():
    global _background_started
    if _background_started:
        return

    with _background_lock:
        if _background_started:
            return
        _start_mqtt_ingestion()
        _background_started = True


@app.before_request
def _bootstrap_background_services():
    _ensure_background_services_started()


# ========== API ENDPOINTS ==========

@app.route('/api/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        'status': 'ok',
        'timestamp': utcnow().isoformat(),
        'environment': APP_ENV,
        'mqtt_enabled': MQTT_ENABLED,
        'mqtt_connected': bool(_mqtt_client and _mqtt_client.is_connected()) if mqtt else False,
        'local_addresses': _get_local_addresses(),
    })


@app.route('/admin/login', methods=['GET', 'POST'])
def admin_login():
    error = None
    next_url = request.args.get('next') or '/admin/map'

    if request.method == 'POST':
        username = (request.form.get('username') or '').strip()
        password = request.form.get('password') or ''
        next_url = request.form.get('next') or '/admin/map'

        if username == ADMIN_USERNAME and password == ADMIN_PASSWORD:
            session['admin_authenticated'] = True
            session['admin_username'] = username
            return redirect(next_url)

        error = 'Invalid admin credentials'

    return render_template('admin_login.html', error=error, next_url=next_url)


@app.route('/admin/logout', methods=['POST'])
def admin_logout():
    session.pop('admin_authenticated', None)
    session.pop('admin_username', None)
    return redirect(url_for('admin_login'))


@app.route('/api/users', methods=['POST'])
def create_user():
    """Register a new user"""
    try:
        if not _is_api_authorized():
            return jsonify({'error': 'Unauthorized'}), 401

        data = request.json
        
        # Check if user exists
        existing_user = User.query.filter_by(user_id=data['user_id']).first()
        if existing_user:
            return jsonify({'error': 'User already exists'}), 409
        
        user = User(
            user_id=data['user_id'],
            email=data['email'],
            full_name=data['full_name'],
            department=data.get('department', ''),
        )
        
        db.session.add(user)
        db.session.commit()
        
        return jsonify({'user_id': user.user_id, 'email': user.email}), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


@app.route('/api/telemetry', methods=['POST'])
def receive_telemetry():
    """
    Primary endpoint: Receive location telemetry from mobile app.
    
    Expected payload:
    {
        "session_id": "string",
        "locations": [
            {
                "latitude": float,
                "longitude": float,
                "accuracy": float,
                "timestamp": ISO8601 datetime,
                ...
            }
        ]
    }
    """
    try:
        if not _is_api_authorized():
            return jsonify({'error': 'Unauthorized'}), 401

        data = request.json or {}
        session_id = data.get('session_id')
        session_obj = ActivitySession.query.filter_by(session_id=session_id).first() if session_id else None
        if not session_obj:
            return jsonify({'error': 'Session not found'}), 404

        result = _process_telemetry_batch(session_obj, data.get('locations') or [])
        
        return jsonify({
            'status': 'ok',
            'processed': result.get('processed', 0),
            'rejected': result.get('rejected', 0),
            'timestamp': utcnow().isoformat(),
        }), 200
    
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


@app.route('/api/device/ingest', methods=['POST'])
def ingest_device_payload():
    """Ingest telemetry from IoT/mobile edge clients and auto-manage active session."""
    try:
        if not _is_api_authorized():
            return jsonify({'error': 'Unauthorized'}), 401

        payload = request.json or {}
        result = _ingest_device_payload(payload, source='api-device')
        return jsonify({
            'status': 'ok',
            **result,
            'timestamp': utcnow().isoformat(),
        }), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


@app.route('/api/sessions', methods=['POST'])
def create_session():
    """Create a new activity session"""
    try:
        if not _is_api_authorized():
            return jsonify({'error': 'Unauthorized'}), 401

        data = request.json
        user_id = data['user_id']
        device_id = data['device_id']
        activity_type = (data.get('activity_type') or 'football').lower()
        athlete_name = (data.get('athlete_name') or user_id).strip()
        coach_id = (data.get('coach_id') or '').strip() or None
        coach_name = (data.get('coach_name') or '').strip() or None
        wearable_enabled = bool(data.get('wearable_enabled'))

        existing_user = User.query.filter_by(user_id=user_id).first()
        if not existing_user:
            safe_user = ''.join(ch for ch in user_id if ch.isalnum() or ch in ('-', '_')) or 'athlete'
            user = User(
                user_id=user_id,
                email=f'{safe_user}@unidel.local',
                full_name=athlete_name,
                department='Sports Science',
            )
            db.session.add(user)
            db.session.flush()
        else:
            existing_user.full_name = athlete_name or existing_user.full_name

        _upsert_athlete_profile(
            athlete_id=user_id,
            athlete_name=athlete_name,
            coach_id=coach_id,
            coach_name=coach_name,
            sport=activity_type,
            device_id=device_id,
            wearable_enabled=wearable_enabled,
        )
        
        session_id = f"{user_id}_{utcnow().timestamp()}"
        
        session = ActivitySession(
            session_id=session_id,
            user_id=user_id,
            device_id=device_id,
            status='active',
            activity_type=activity_type,
            athlete_name=athlete_name,
            coach_id=coach_id,
            coach_name=coach_name,
        )
        
        db.session.add(session)
        db.session.commit()

        socketio.emit('session_started', {
            'session_id': session_id,
            'user_id': user_id,
            'athlete_name': athlete_name,
            'coach_id': coach_id,
            'coach_name': coach_name,
            'sport_mode': activity_type,
            'start_time': session.start_time.isoformat(),
        }, namespace='/admin')
        
        return jsonify({'session_id': session_id, 'athlete_name': athlete_name, 'coach_id': coach_id}), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


@app.route('/api/athletes', methods=['GET', 'POST'])
def manage_athletes():
    try:
        if request.method == 'GET':
            profiles = AthleteProfile.query.order_by(AthleteProfile.athlete_name.asc()).all()
            return jsonify({'athletes': [profile.to_dict() for profile in profiles]}), 200

        if not _is_api_authorized():
            return jsonify({'error': 'Unauthorized'}), 401

        data = request.json or {}
        athlete_id = (data.get('athlete_id') or '').strip()
        athlete_name = (data.get('athlete_name') or athlete_id).strip()
        sport = (data.get('sport') or 'football').strip().lower()
        if not athlete_id:
            return jsonify({'error': 'athlete_id is required'}), 400

        profile = _upsert_athlete_profile(
            athlete_id=athlete_id,
            athlete_name=athlete_name,
            coach_id=(data.get('coach_id') or '').strip() or None,
            coach_name=(data.get('coach_name') or '').strip() or None,
            sport=sport,
            device_id=(data.get('device_id') or '').strip() or None,
            wearable_enabled=bool(data.get('wearable_enabled')),
        )

        existing_user = User.query.filter_by(user_id=athlete_id).first()
        if existing_user is None:
            safe_user = ''.join(ch for ch in athlete_id if ch.isalnum() or ch in ('-', '_')) or 'athlete'
            db.session.add(User(
                user_id=athlete_id,
                email=f'{safe_user}@unidel.local',
                full_name=athlete_name,
                department='Sports Science',
            ))
        else:
            existing_user.full_name = athlete_name

        db.session.commit()
        return jsonify(profile.to_dict()), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


@app.route('/api/coaches/<coach_id>/athletes', methods=['GET'])
def get_coach_athletes(coach_id):
    try:
        athletes = AthleteProfile.query.filter_by(coach_id=coach_id).order_by(AthleteProfile.athlete_name.asc()).all()
        return jsonify({
            'coach_id': coach_id,
            'athletes': [athlete.to_dict() for athlete in athletes],
        }), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 400


@app.route('/api/sessions/<session_id>', methods=['GET'])
def get_session(session_id):
    """Get session details with statistics"""
    try:
        session = ActivitySession.query.filter_by(session_id=session_id).first()
        if not session:
            return jsonify({'error': 'Session not found'}), 404
        
        stats = GeoCalculator.calculate_session_stats(session_id)
        result = session.to_dict()
        result.update(stats)
        
        return jsonify(result), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 400


@app.route('/api/sessions/<session_id>', methods=['PUT'])
def update_session(session_id):
    """Update session status (end/pause/resume)"""
    try:
        if not _is_api_authorized():
            return jsonify({'error': 'Unauthorized'}), 401

        data = request.json
        session = ActivitySession.query.filter_by(session_id=session_id).first()
        
        if not session:
            return jsonify({'error': 'Session not found'}), 404
        
        if 'status' in data:
            session.status = data['status']
        
        if data.get('status') == 'completed':
            session.end_time = utcnow()
            stats = GeoCalculator.calculate_session_stats(session_id)
            session.total_distance = stats.get('total_distance', 0)
            session.average_speed = stats.get('average_speed', 0)
            session.max_speed = stats.get('max_speed', 0)
            session.calories_burned = stats.get('calories_burned', 0)
        
        db.session.commit()

        if data.get('status') == 'completed':
            socketio.emit('session_ended', {
                'session_id': session_id,
                'end_time': session.end_time.isoformat() if session.end_time else utcnow().isoformat(),
                'total_distance': session.total_distance,
            }, namespace='/admin')
        
        return jsonify(session.to_dict()), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


@app.route('/api/sessions/<session_id>/telemetry', methods=['GET'])
def get_session_telemetry(session_id):
    """Get all telemetry points for a session"""
    try:
        telemetry = LocationTelemetry.query.filter_by(session_id=session_id).order_by(
            LocationTelemetry.timestamp
        ).all()
        
        return jsonify({
            'session_id': session_id,
            'points': [t.to_dict() for t in telemetry],
            'count': len(telemetry),
        }), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 400


@app.route('/api/users/<user_id>/stats', methods=['GET'])
def get_user_stats(user_id):
    """Get user's activity statistics for today"""
    try:
        from datetime import date
        today = date.today()
        
        stats = ActivityStats.query.filter_by(user_id=user_id, date=today).first()
        
        if not stats:
            return jsonify({
                'user_id': user_id,
                'date': today.isoformat(),
                'total_distance': 0,
                'total_duration': 0,
                'session_count': 0,
                'average_speed': 0,
                'calories_burned': 0,
            }), 200
        
        return jsonify({
            'user_id': user_id,
            'date': today.isoformat(),
            'total_distance': stats.total_distance,
            'total_duration': stats.total_duration,
            'session_count': stats.session_count,
            'average_speed': stats.average_speed,
            'calories_burned': stats.calories_burned,
        }), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 400


@app.route('/api/admin/sessions', methods=['GET'])
def get_admin_sessions():
    auth_redirect = _require_admin_auth()
    if auth_redirect:
        return jsonify({'error': 'Unauthorized'}), 401

    _expire_stale_sessions()

    active_sessions = ActivitySession.query.filter(
        ActivitySession.status.in_(['active', 'paused'])
    ).order_by(ActivitySession.start_time.desc()).all()

    payload = []
    for active_session in active_sessions:
        points = LocationTelemetry.query.filter_by(session_id=active_session.session_id).order_by(
            LocationTelemetry.timestamp.asc()
        ).all()
        stats = GeoCalculator.calculate_session_stats(active_session.session_id)
        payload.append({
            'id': active_session.session_id,
            'userId': active_session.user_id,
            'athleteName': active_session.athlete_name or active_session.user_id,
            'coachId': active_session.coach_id,
            'coachName': active_session.coach_name,
            'status': active_session.status,
            'startTime': active_session.start_time.isoformat() if active_session.start_time else None,
            'distance': stats.get('total_distance', 0),
            'speed': stats.get('average_speed', 0),
            'heartRate': points[-1].heart_rate if points else None,
            'points': [{'lat': point.latitude, 'lng': point.longitude} for point in points],
        })

    return jsonify({'sessions': payload}), 200


@app.route('/api/presentation/metrics', methods=['GET'])
def presentation_metrics():
    """Return live dashboard metrics derived from persisted telemetry."""
    try:
        _expire_stale_sessions()

        sport = request.args.get('sport', _simulation_state['sport_mode'])
        _simulation_state['sport_mode'] = sport
        _presentation_runtime['sport_mode'] = sport

        sport_key = (sport or '').lower()
        active_sessions_query = ActivitySession.query.filter_by(status='active')
        if sport_key:
            active_sessions_query = active_sessions_query.filter_by(activity_type=sport_key)

        active_sessions = active_sessions_query.order_by(ActivitySession.start_time.desc()).all()
        session_ids = [s.session_id for s in active_sessions]

        telemetry_query = LocationTelemetry.query
        if session_ids:
            telemetry_query = telemetry_query.filter(LocationTelemetry.session_id.in_(session_ids))

        recent_points = telemetry_query.order_by(LocationTelemetry.timestamp.desc()).limit(600).all()

        gps_points = len(recent_points)
        within_count = sum(1 for point in recent_points if point.is_within_geofence)
        geofence_compliance = round((within_count / gps_points) * 100, 1) if gps_points else 100.0

        latency_values = []
        for point in recent_points[:200]:
            if point.received_at and point.timestamp:
                latency_values.append(max(0, (point.received_at - point.timestamp).total_seconds() * 1000))
        avg_latency_ms = int(sum(latency_values) / len(latency_values)) if latency_values else 0

        athletes = []
        for idx, session in enumerate(active_sessions[:6]):
            latest = LocationTelemetry.query.filter_by(session_id=session.session_id).order_by(LocationTelemetry.timestamp.desc()).first()
            if not latest:
                continue

            speed = float(latest.speed or 0.0)
            load = int(min(100, max(0, speed * 10 + 20)))
            measured_or_estimated_hr = latest.heart_rate or int(min(198, max(86, 84 + speed * 11)))
            risk = int(min(100, max(0, (speed * 6.2) + (0 if latest.is_within_geofence else 25))))

            if risk >= 80:
                status = 'CRITICAL'
                zone = 'WATCH'
            elif risk >= 60:
                status = 'WARNING'
                zone = 'PUSH'
            else:
                status = 'NORMAL'
                zone = 'SAFE'

            athletes.append({
                'id': f"ATH-{idx + 1}",
                'name': session.athlete_name or session.user_id,
                'speed': round(speed, 1),
                'heart_rate': measured_or_estimated_hr,
                'load': load,
                'zone': zone,
                'x': round((((latest.longitude or 6.1995) - 6.1940) / (6.2050 - 6.1940)) * 100, 2),
                'y': round((((latest.latitude or 5.6650) - 5.6600) / (5.6700 - 5.6600)) * 100, 2),
                'fall_detected': False,
                'risk_score': risk,
                'status': status,
            })

        critical_alerts = sum(1 for a in athletes if a.get('status') == 'CRITICAL')
        warning_alerts = sum(1 for a in athletes if a.get('status') == 'WARNING')
        abnormal_hr_count = sum(1 for a in athletes if a.get('heart_rate', 0) >= 168)
        risk_index = int(sum(a.get('risk_score', 0) for a in athletes) / len(athletes)) if athletes else 0

        confidence = int(max(0, min(100, (geofence_compliance + (100 if avg_latency_ms == 0 else max(0, 100 - min(avg_latency_ms / 10, 100)))) / 2)))
        _simulation_series.append(confidence)

        live_events = []
        if session_ids:
            live_events.append(f"{sport} live tracking active for {len(session_ids)} athlete session(s)")
        if gps_points:
            live_events.append(f"{gps_points} recent telemetry points processed")
        if critical_alerts:
            live_events.append(f"{sport} CRITICAL alert: {critical_alerts} athlete(s) require immediate intervention")
        if warning_alerts:
            live_events.append(f"{sport} WARNING trend: {warning_alerts} athlete(s) approaching stress threshold")
        if not live_events:
            live_events.append(f"No active {sport} sessions yet. Start tracking from athlete client.")

        return jsonify({
            'timestamp': utcnow().isoformat(),
            'sport_mode': sport,
            'runtime': {
                'tracking_active': _presentation_runtime['tracking_active'],
                'paused': _presentation_runtime['paused'],
                'session_id': _presentation_runtime['session_id'],
            },
            'metrics': {
                'active_sessions': len(session_ids),
                'gps_points': gps_points,
                'sync_success': 100.0 if gps_points else 0.0,
                'geofence_compliance': geofence_compliance,
                'alerts_today': critical_alerts + warning_alerts,
                'avg_latency_ms': avg_latency_ms,
                'risk_index': risk_index,
                'critical_alerts': critical_alerts,
                'warning_alerts': warning_alerts,
                'abnormal_hr_count': abnormal_hr_count,
                'device_signal_dbm': -60,
            },
            'series': list(_simulation_series),
            'events': live_events,
            'athletes': athletes,
        }), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 400


@app.route('/api/presentation/control', methods=['POST'])
def presentation_control():
    """Control endpoint for presentation tracking operations."""
    try:
        data = request.json or {}
        action = (data.get('action') or '').lower()
        sport = data.get('sport', _presentation_runtime['sport_mode'])
        _presentation_runtime['sport_mode'] = sport

        if action == 'start':
            if _presentation_runtime['tracking_active'] and _presentation_runtime['session_id']:
                return jsonify({
                    'status': 'ok',
                    'message': 'Tracking already active',
                    'session_id': _presentation_runtime['session_id'],
                    'runtime': _presentation_runtime,
                }), 200

            user_id = _ensure_presentation_user()
            session_id = f"PRES_{utcnow().strftime('%Y%m%d%H%M%S')}_{uuid.uuid4().hex[:5]}"

            session = ActivitySession(
                session_id=session_id,
                user_id=user_id,
                status='active',
                activity_type=sport.lower(),
                device_id='unidel-presentation-console',
            )
            db.session.add(session)
            db.session.commit()

            _presentation_runtime['tracking_active'] = True
            _presentation_runtime['paused'] = False
            _presentation_runtime['session_id'] = session_id

            socketio.emit('session_started', {
                'session_id': session_id,
                'user_id': user_id,
                'sport_mode': sport,
                'start_time': session.start_time.isoformat(),
            }, namespace='/admin')

            return jsonify({
                'status': 'ok',
                'message': 'Tracking started',
                'session_id': session_id,
                'runtime': _presentation_runtime,
            }), 200

        if action == 'pause':
            if not _presentation_runtime['tracking_active']:
                return jsonify({'error': 'No active tracking session'}), 409

            _presentation_runtime['paused'] = True
            session = ActivitySession.query.filter_by(session_id=_presentation_runtime['session_id']).first()
            if session:
                session.status = 'paused'
                db.session.commit()

            return jsonify({'status': 'ok', 'message': 'Tracking paused', 'runtime': _presentation_runtime}), 200

        if action == 'resume':
            if not _presentation_runtime['tracking_active']:
                return jsonify({'error': 'No active tracking session'}), 409

            _presentation_runtime['paused'] = False
            session = ActivitySession.query.filter_by(session_id=_presentation_runtime['session_id']).first()
            if session:
                session.status = 'active'
                db.session.commit()

            return jsonify({'status': 'ok', 'message': 'Tracking resumed', 'runtime': _presentation_runtime}), 200

        if action == 'stop':
            if not _presentation_runtime['tracking_active'] or not _presentation_runtime['session_id']:
                return jsonify({'error': 'No active tracking session'}), 409

            session_id = _presentation_runtime['session_id']
            session = ActivitySession.query.filter_by(session_id=session_id).first()
            stats = {'total_distance': 0}

            if session:
                session.status = 'completed'
                session.end_time = utcnow()
                stats = GeoCalculator.calculate_session_stats(session_id)
                session.total_distance = stats.get('total_distance', 0)
                session.average_speed = stats.get('average_speed', 0)
                session.max_speed = stats.get('max_speed', 0)
                session.calories_burned = stats.get('calories_burned', 0)
                db.session.commit()

            socketio.emit('session_ended', {
                'session_id': session_id,
                'end_time': utcnow().isoformat(),
                'total_distance': stats.get('total_distance', 0),
            }, namespace='/admin')

            _presentation_runtime['tracking_active'] = False
            _presentation_runtime['paused'] = False
            _presentation_runtime['session_id'] = None

            return jsonify({
                'status': 'ok',
                'message': 'Tracking stopped',
                'session_stats': stats,
                'runtime': _presentation_runtime,
            }), 200

        return jsonify({'error': 'Unsupported action'}), 400
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 400


# ========== SOCKET.IO EVENTS (For Admin Dashboard) ==========

@socketio.on('connect', namespace='/admin')
def admin_connect():
    """Admin client connects"""
    if not _is_admin_authenticated():
        return False
    print(f'Admin connected: {request.sid}')
    emit('connection_response', {'data': 'Connected'})


@socketio.on('disconnect', namespace='/admin')
def admin_disconnect():
    """Admin client disconnects"""
    print(f'Admin disconnected: {request.sid}')


@socketio.on('subscribe_session', namespace='/admin')
def subscribe_to_session(data):
    """Subscribe to real-time updates for a specific session"""
    session_id = data['session_id']
    join_room(f'session_{session_id}', namespace='/admin')
    emit('subscribed', {'session_id': session_id})


@socketio.on('unsubscribe_session', namespace='/admin')
def unsubscribe_from_session(data):
    """Unsubscribe from a session"""
    session_id = data['session_id']
    leave_room(f'session_{session_id}', namespace='/admin')
    emit('unsubscribed', {'session_id': session_id})


# Broadcast location update to specific session room
def broadcast_location_update(session_id: str, location_data: dict):
    """Broadcast location update via Socket.io"""
    socketio.emit('location_update', location_data, namespace='/admin')


# ========== ADMIN DASHBOARD ROUTE ==========

@app.route('/', methods=['GET'])
def index():
    """Render presentation homepage with splash and sports selection."""
    return render_template('presentation_home.html')


@app.route('/admin/map', methods=['GET'])
def admin_map():
    """Render admin dashboard with live map"""
    auth_redirect = _require_admin_auth()
    if auth_redirect:
        return auth_redirect
    return render_template('admin_map.html', admin_username=session.get('admin_username', ADMIN_USERNAME))


@app.route('/sport/football', methods=['GET'])
def sport_football():
    """Render football sport detail page with live tracking"""
    return render_template('sport_football.html')


@app.route('/sport/athletics', methods=['GET'])
def sport_athletics():
    """Render athletics sport detail page with live tracking"""
    return render_template('sport_athletics.html')


@app.route('/sport/basketball', methods=['GET'])
def sport_basketball():
    """Render basketball sport detail page with live tracking"""
    return render_template('sport_basketball.html')


@app.route('/mobile/tracker', methods=['GET'])
def mobile_tracker():
    """Lightweight mobile web tracker for real phone GPS streaming."""
    return render_template('mobile_tracker.html')


# ========== ERROR HANDLERS ==========

@app.errorhandler(404)
def not_found(error):
    return jsonify({'error': 'Resource not found'}), 404


@app.errorhandler(500)
def internal_error(error):
    db.session.rollback()
    return jsonify({'error': 'Internal server error'}), 500


@app.after_request
def add_security_headers(response):
    response.headers['X-Content-Type-Options'] = 'nosniff'
    response.headers['X-Frame-Options'] = 'SAMEORIGIN'
    response.headers['Referrer-Policy'] = 'strict-origin-when-cross-origin'
    if IS_PRODUCTION:
        response.headers['Strict-Transport-Security'] = 'max-age=31536000; includeSubDomains'
    return response


if __name__ == '__main__':
    with app.app_context():
        db.create_all()
        _ensure_runtime_schema()
    _ensure_background_services_started()
    port = int(os.getenv('PORT', '5000'))
    socketio.run(app, host='0.0.0.0', port=port, debug=not IS_PRODUCTION)
