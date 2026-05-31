<div align="center">
  <picture>
    <source media="(prefers-color-scheme: light)" srcset="docs/assets/hero-animated-light.svg" />
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-animated.svg" />
    <img src="docs/assets/hero-animated.svg" alt="UNIDEL Tracker Animated Hero" width="100%" />
  </picture>

  <h1>UNIDEL Real-Time Physical Activity Tracker</h1>
  <p><strong>Production-ready sports tracking platform with live telemetry, geofence-aware distance logic, and client-friendly deployment.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/Backend-Flask_3.0-0b4f6c?style=for-the-badge" alt="Flask" />
    <img src="https://img.shields.io/badge/Mobile-Flutter-136f63?style=for-the-badge" alt="Flutter" />
    <img src="https://img.shields.io/badge/Realtime-Socket.IO-cb997e?style=for-the-badge" alt="Socket.IO" />
    <img src="https://img.shields.io/badge/Database-PostgreSQL_/_SQLite-8a5a44?style=for-the-badge" alt="Database" />
  </p>
</div>

---

## Why This Project Stands Out

UNIDEL Tracker is a full-stack activity monitoring system tailored for a sports complex workflow.

- Live location tracking with automatic stream updates.
- Geofence validation to accept only in-zone coordinates.
- Haversine-based distance and speed analytics.
- Offline queue and delayed sync for unstable networks.
- Admin dashboard for multi-session visualization.

<div align="center">
  <img src="docs/assets/pipeline-animated.svg" alt="Animated Data Pipeline" width="100%" />
</div>

---

## Animated Product Preview

<div align="center">
  <img src="docs/assets/demo-loop.svg" alt="Animated UNIDEL Product Demo" width="100%" />
</div>

This animated section is README-native and designed to give clients an immediate product feel before they run the app.

---

## Brand Direction

The visual style uses a sport-tech palette tuned for trust, energy, and clarity.

| Token | Hex | Use |
|---|---|---|
| Deep Navy | `#08142A` | Primary background and premium framing |
| Ocean Teal | `#0B4F6C` | Core product identity and labels |
| Live Mint | `#6FFFE9` | Realtime stream highlights and active status |
| Signal Amber | `#FFD166` | Data-flow accents and progression |
| Action Coral | `#E76F51` | Alerts, emphasis, and motion accents |

---

## Visual Product Surface

### Core Interfaces

- Athlete tracking interface: [backend/templates/mobile_tracker.html](backend/templates/mobile_tracker.html)
- Presentation landing page: [backend/templates/presentation_home.html](backend/templates/presentation_home.html)
- Admin login and map: [backend/templates/admin_login.html](backend/templates/admin_login.html), [backend/templates/admin_map.html](backend/templates/admin_map.html)

### Realtime Client Logic

- Map and admin stream logic: [backend/static/js/admin_map.js](backend/static/js/admin_map.js)
- Mobile tracker front-end behavior: [backend/static/js/mobile_tracker.js](backend/static/js/mobile_tracker.js)
- Sport page interactions: [backend/static/js/sport_page.js](backend/static/js/sport_page.js)

---

## Architecture

```text
Mobile App (Flutter) -> Flask API -> PostgreSQL
         |                |
         |                -> Socket.IO -> Admin Map (Leaflet)
         |
         -> SQLite Offline Cache -> Deferred Sync
```

### Backend Services

- Main server entry point: [backend/app.py](backend/app.py)
- Dependency spec: [backend/requirements.txt](backend/requirements.txt)
- Gunicorn settings: [backend/gunicorn.conf.py](backend/gunicorn.conf.py)

### Flutter App

- App entry point: [frontend/unidel_tracker/lib/main.dart](frontend/unidel_tracker/lib/main.dart)
- Domain modules: [frontend/unidel_tracker/lib/models](frontend/unidel_tracker/lib/models)
- Services and sync: [frontend/unidel_tracker/lib/services](frontend/unidel_tracker/lib/services)

---

## One-Click Client Delivery

This repository now supports a clean handoff for non-technical clients.

### First Run (Fresh Windows PC)

1. Run [install.bat](install.bat)
2. Wait for setup to complete
3. Run [start_client.bat](start_client.bat)

### Optional Direct Admin Launch

- Run `start_client.bat admin`

### What install.bat Does

- Detects Python.
- Installs Python with `winget` if missing (on supported Windows setups).
- Creates isolated environment in `backend/.venv_client`.
- Installs all backend dependencies.

### What start_client.bat Does

- Uses portable executable if available.
- Otherwise uses `backend/.venv_client`.
- Validates dependencies and installs only when needed.
- Opens browser automatically at `http://127.0.0.1:5000/`.

---

## API Highlights

### Create User

`POST /api/users`

```json
{
  "user_id": "user_001",
  "email": "student@unidel.edu.ng",
  "full_name": "John Doe",
  "department": "Engineering"
}
```

### Start Session

`POST /api/sessions`

```json
{
  "user_id": "user_001",
  "device_id": "device_android_001"
}
```

### Push Telemetry

`POST /api/telemetry`

```json
{
  "session_id": "user_001_1704067200",
  "locations": [
    {
      "latitude": 5.6650,
      "longitude": 6.1995,
      "accuracy": 5.2,
      "altitude": 200.5,
      "speed": 2.5,
      "timestamp": "2024-01-01T10:30:00Z"
    }
  ]
}
```

---

## Tracking and Distance Model

Distance is derived from the Haversine formulation:

$$
 d = R \cdot 2 \cdot \operatorname{atan2}(\sqrt{a}, \sqrt{1-a})
$$

with

$$
 a = \sin^2\left(\frac{\Delta \phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta \lambda}{2}\right)
$$

Operational logic includes:

- 5-second standard location polling.
- Slower polling under low battery.
- Geofence rejection for outside coordinates.
- Session total distance, average speed, and max speed updates.

---

## Quick Commands

### Standard Windows Startup

```bat
start.bat
```

### Admin-First Startup

```bat
start_client.bat admin
```

### Build Portable Client Package

```bat
build_client_package.bat
```

Package output:

- [dist_client/UNIDEL-Tracker-Client](dist_client/UNIDEL-Tracker-Client)

---

## Documentation

- Device integration notes: [docs/device_integration.md](docs/device_integration.md)
- PostgreSQL schema: [docs/postgresql_schema.sql](docs/postgresql_schema.sql)
- SQLite schema: [docs/sqlite_schema.sql](docs/sqlite_schema.sql)

---

## Support and Ownership

- Project type: Proprietary delivery for UNIDEL Sports Complex
- Version: 1.0.0
- Last refresh: 2026-05-31

For operational support, open an issue in your private repository or contact the delivery owner.
