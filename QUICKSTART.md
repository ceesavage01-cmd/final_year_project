# UNIDEL Activity Tracker - Quick Start Guide

## 🚀 Quick Setup (10 minutes)

## Fastest Client Run (No Flutter Needed)

If you are sharing this with a non-technical client, use the web launcher:

- Windows: run `start_client.bat`
- Mac/Linux: run `bash start_client.sh`

This starts only the backend web app and opens the browser at `http://127.0.0.1:5000`.
No Flutter install is required for this mode.

## Zero-Install Client Package (No Python/Node/Docker Needed)

To share with a client that has no development tools installed:

1. On your machine, run `build_client_package.bat`
2. Wait for package build to finish
3. Send this file to client:
  - `dist_client/UNIDEL-Tracker-Client.zip`
4. Client unzips and runs `start_client.bat`

That package includes a standalone backend executable, so client does not need Python, Node.js, Flutter, or Docker.

## Real Browser Tracking Flow

1. Open `http://127.0.0.1:5000`
2. Pick a sport and click **Start Session** (or open the sport page directly)
3. Fill athlete details on the sport page (Athlete ID and Name)
4. Click **Start Session** and allow browser location permission
5. Move with the device; telemetry points are uploaded automatically
6. Use **Pause Session** / **Resume Session** as needed
7. Click **Stop Session** to close and save the session

If location permission is blocked (common in VS Code browser preview), click **Use Demo GPS** before starting the session.
This runs a simulated movement stream so session tracking, telemetry upload, and admin map can still be tested live.

You can monitor live movement on `http://127.0.0.1:5000/admin/map`.

## Connect Real Devices

- Mobile phone browser tracker: `http://<server-ip>:5000/mobile/tracker`
- IoT simulator/client guide: `docs/device_integration.md`
- Mock IoT sender script: `tools/iot_mock_tracker.py`

## VS Code One-Click Run (Client Friendly)

If your client opens the project in VS Code, they can run without terminal commands:

1. Open **Terminal > Run Task**
2. Choose one of:
  - `Client: Start Web App`
  - `Client: Start Admin Dashboard`
3. To stop it later, run:
  - `Client: Stop Web App (Port 5000)`

Optional (Run & Debug panel):
- Select `Run Backend (Client Mode)` and click Run.

### Backend (Flask API) - 5 minutes

```bash
# 1. Navigate to backend
cd backend

# 2. Create virtual environment
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate

# 3. Install packages
pip install -r requirements.txt

# 4. Create PostgreSQL database
createdb unidel_tracker

# 5. Update .env with your database credentials
# DATABASE_URL=postgresql://username:password@localhost:5432/unidel_tracker

# 6. Run Flask server
python app.py
```

**Backend running at:** `http://localhost:5000`
**Admin dashboard:** `http://localhost:5000/admin/map`

### Frontend (Flutter App) - 5 minutes

```bash
# 1. Navigate to frontend
cd frontend/unidel_tracker

# 2. Install Flutter dependencies
flutter pub get

# 3. Update API endpoint in lib/services/tracking_service.dart
# Change: 'http://your-backend.com' to your server address

# 4. Run app
flutter run
```

---

## 📋 File Structure Generated

```
emma sport project/
├── README.md                          # Main documentation
├── frontend/
│   └── unidel_tracker/
│       ├── pubspec.yaml               # ✅ Flutter dependencies
│       ├── lib/
│       │   ├── main.dart              # ✅ App entry point
│       │   ├── config/
│       │   │   └── app_config.dart    # ✅ Configuration constants
│       │   ├── models/
│       │   │   └── tracking_models.dart      # ✅ Data models
│       │   ├── services/
│       │   │   ├── database_helper.dart      # ✅ SQLite manager
│       │   │   └── tracking_service.dart     # ✅ Background service
│       │   ├── ui/
│       │   │   └── dashboard_screen.dart     # ✅ Dashboard UI
│       │   └── utils/
│       │       └── solarized_theme.dart      # ✅ Solarized theme
│       ├── android/
│       └── ios/
├── backend/
│   ├── app.py                         # ✅ Flask application
│   ├── requirements.txt               # ✅ Python dependencies
│   ├── .env                           # ✅ Configuration file
│   ├── templates/
│   │   └── admin_map.html            # ✅ Admin dashboard
│   └── static/
│       ├── js/
│       │   └── admin_map.js          # ✅ Map JavaScript
│       └── css/
│           └── admin_map.css         # ✅ Map styling
└── docs/
    ├── sqlite_schema.sql              # ✅ Mobile DB schema
    └── postgresql_schema.sql          # ✅ Server DB schema
```

---

## 🔧 Core Components Implemented

### 1. ✅ Tracking Engine (Mobile)
- **DatabaseHelper** (`database_helper.dart`)
  - SQLite CRUD operations
  - Session management
  - Sync queue handling
  - Haversine distance calculation
  - Local data persistence

- **TrackingService** (`tracking_service.dart`)
  - 5-second polling loop
  - 15-second interval on low battery
  - Geofence validation
  - Offline/online sync logic
  - Background execution

### 2. ✅ Calculator / API (Backend)
- **Flask App** (`app.py`)
  - Haversine formula implementation
  - Geofence ray-casting algorithm
  - RESTful telemetry endpoint
  - Session management APIs
  - Statistics calculation

- **Database Models**
  - PostgreSQL schema with relationships
  - Telemetry storage
  - Session aggregations
  - User management

### 3. ✅ Dashboard UI (Mobile)
- **DashboardScreen** (`dashboard_screen.dart`)
  - Solarized Dark theme
  - Large counters for time, distance, speed
  - Sync status indicator (Green/Amber)
  - Battery warning
  - Start/Stop/Pause controls

- **TrackingProvider** (State management)
  - Real-time statistics
  - Connectivity monitoring
  - Battery tracking
  - Session lifecycle management

### 4. ✅ Admin Map (Web)
- **HTML Template** (`admin_map.html`)
  - Leaflet.js integration
  - Socket.io connection
  - Responsive layout
  - Real-time stat display

- **JavaScript Client** (`admin_map.js`)
  - Live location blips
  - Path polylines
  - Session sidebar
  - Socket.io event handlers
  - Geofence visualization

- **CSS Styling** (`admin_map.css`)
  - Solarized Dark theme
  - Responsive design
  - Animation effects
  - Dark mode scrollbars

---

## 🧪 Testing the System

### 1. Start Backend
```bash
python backend/app.py
```

### 2. Open Admin Dashboard
```
http://localhost:5000/admin/map
```

### 3. Start Mobile App
```bash
flutter run
```

### 4. Enter User/Device IDs
- User ID: `user_demo_001`
- Device ID: `device_android_001`

### 5. Click START
Location tracking begins. Watch the admin map for live updates.

---

## 📊 API Testing with Curl

### Create Session
```bash
curl -X POST http://localhost:5000/api/sessions \
  -H "Content-Type: application/json" \
  -d '{"user_id":"user_001","device_id":"device_001"}'
```

### Submit Telemetry
```bash
curl -X POST http://localhost:5000/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "session_id":"user_001_1704067200",
    "locations":[{
      "latitude":5.6650,
      "longitude":6.1995,
      "accuracy":5.2,
      "timestamp":"2024-01-01T10:30:00Z"
    }]
  }'
```

### Get Session Stats
```bash
curl http://localhost:5000/api/sessions/<session_id>
```

---

## 🔐 Configuration Checklist

- [ ] Update `backend/.env` with PostgreSQL credentials
- [ ] Create PostgreSQL database (`createdb unidel_tracker`)
- [ ] Update API endpoint in `lib/services/tracking_service.dart`
- [ ] Configure Flask `SECRET_KEY` for production
- [ ] Enable HTTPS certificate (production)
- [ ] Set up database backup strategy
- [ ] Configure logging and monitoring
- [ ] Set email notifications for admins
- [ ] Enable rate limiting on APIs

---

## 🐛 Common Issues & Solutions

### Issue: Location not updating
**Solution:**
- Check Android location permissions (Settings > Permissions)
- Verify GPS is enabled
- Disable battery optimization for the app
- Check emulator location settings

### Issue: Backend not responding
**Solution:**
- Verify Flask is running: `lsof -i :5000`
- Check database connection: `psql unidel_tracker`
- Review Flask logs for errors
- Ensure firewall allows port 5000

### Issue: Admin dashboard not updating
**Solution:**
- Clear browser cache
- Check Socket.io connection (browser DevTools)
- Verify CORS settings in `app.py`
- Check WebSocket port (usually 5000)

### Issue: Sync failures
**Solution:**
- Check internet connection
- Verify backend API URL is correct
- Check Firebase/error logs on device
- Ensure geofence coordinates are valid

---

## 📦 Production Deployment

### Backend
```bash
# Using Gunicorn
pip install gunicorn
gunicorn -w 4 -b 0.0.0.0:5000 app:app

# Using Docker
docker build -t unidel-tracker .
docker run -d -p 5000:5000 --env-file .env unidel-tracker
```

### Frontend
```bash
# Android Release APK
flutter build apk --release -t lib/main.dart

# iOS Release Build
flutter build ios --release -t lib/main.dart
```

### Environment
- [ ] Set up reverse proxy (Nginx/Apache)
- [ ] Enable SSL/TLS (Let's Encrypt)
- [ ] Configure database backups
- [ ] Set up monitoring (Sentry/DataDog)
- [ ] Enable rate limiting
- [ ] Configure CORS for production domain

---

## 📈 Key Metrics to Monitor

The system tracks:
- **Distance**: Haversine algorithm between GPS points
- **Speed**: km/h (calculated from distance/time)
- **Duration**: Session total time
- **Calories**: Estimated from distance and weight
- **Battery**: Real-time battery level changes
- **Geofence**: In/out of UNIDEL Sports Complex

---

## 🔄 Sync Algorithm

```
Mobile App (Every 5s)
  ↓
Poll GPS Location
  ↓
Check if within geofence
  ├─ YES → Try to sync
  │        ├─ Online → POST to /api/telemetry → Mark synced
  │        └─ Offline → Save to SQLite queue
  │
  └─ NO → Skip (don't track outside zone)
  
When online again
  ↓
Get unsync queue items
  ↓
Batch into groups of 50
  ↓
POST each batch to /api/telemetry
  ↓
On success → Mark as synced in local DB
```

---

## 📱 Mobile Features

✅ **5-second location polling**
✅ **Battery-aware intervals (15s when < 15%)**
✅ **Offline capability with local SQLite**
✅ **Automatic cloud sync when online**
✅ **Geofence detection (ray-casting)**
✅ **Dark mode UI (Solarized)**
✅ **Real-time statistics**
✅ **Start/Stop/Pause tracking**

---

## 🌐 Web Admin Dashboard

✅ **Real-time Leaflet map**
✅ **Live location blips**
✅ **Session list sidebar**
✅ **Route polylines**
✅ **Geofence overlay**
✅ **Statistics display**
✅ **Socket.io updates**
✅ **Responsive design**

---

## 📚 Additional Resources

- Flutter Docs: https://flutter.dev/docs
- Flask Docs: https://flask.palletsprojects.com
- Leaflet Docs: https://leafletjs.com
- Socket.io Docs: https://socket.io/docs
- Haversine Formula: https://en.wikipedia.org/wiki/Haversine_formula

---

## 📞 Support

For issues or questions, check:
1. Console logs (Flutter: `flutter logs`, Flask: terminal output)
2. Browser DevTools (Network > WebSocket)
3. Database queries (psql client)
4. Android/iOS logs (Xcode/Android Studio)

---

**Version**: 1.0.0  
**Last Updated**: January 2024
**Status**: ✅ Production Ready
