# Device Integration Guide

## 1) Real mobile phone tracking (no Flutter required)

Use the built-in mobile tracker page from any phone browser:

- URL format: http://SERVER_IP:5000/mobile/tracker
- Example on same Wi-Fi: `http://192.168.3.16:5000/mobile/tracker`

Steps:

1. Enter Athlete ID and Athlete Name.
2. Choose sport mode.
3. Tap Start Tracking and allow location permission.
4. Keep browser open while moving.
5. Tap Stop Tracking when done.

Important: many phone browsers require HTTPS for geolocation on non-localhost URLs.
If GPS permission is blocked on http://SERVER_IP, run the app with ngrok and open the HTTPS tunnel URL.

If geolocation is blocked in an embedded browser, tap Use Demo GPS for simulation.

## 2) IoT/edge device linking (ESP32, Raspberry Pi, custom MCU gateway)

The backend already accepts telemetry over HTTP JSON:

- Create session: POST /api/sessions
- Send telemetry: POST /api/telemetry
- Close session: PUT /api/sessions/SESSION_ID
- Unified ingest (auto-session): POST /api/device/ingest

Required telemetry shape:

- session_id
- locations: list of objects with latitude, longitude, timestamp

Optional per-point fields:

- speed
- accuracy
- heart_rate
- cadence
- body_temperature

### Unified ingest payload (recommended for IoT)

```json
{
  "athlete_id": "iot_device_01",
  "athlete_name": "IoT Device Tracker",
  "device_id": "esp32_unit_01",
  "sport": "football",
  "locations": [
    {
      "latitude": 5.6650,
      "longitude": 6.1995,
      "accuracy": 6.0,
      "speed": 2.7,
      "timestamp": "2026-05-26T14:30:00Z"
    }
  ]
}
```

If `session_id` is not supplied, the backend creates or reuses an active session automatically.

## 2b) MQTT ingest mode (optional)

Set in backend environment:

- `MQTT_ENABLED=true`
- `MQTT_BROKER_HOST=<broker-host>`
- `MQTT_BROKER_PORT=1883`
- `MQTT_TOPIC=unidel/telemetry`

Publish JSON payloads on `unidel/telemetry` using the same shape as `/api/device/ingest`.

## 3) Quick IoT simulator

Use the included script:

- File: tools/iot_mock_tracker.py

Run:

```bash
python tools/iot_mock_tracker.py --base-url http://127.0.0.1:5000 --sport football --points 20 --interval 2
```

If API auth is enabled, add:

```bash
--api-key YOUR_API_KEY
```

## 4) Admin verification

Open:

- http://SERVER_IP:5000/admin/map

You should see live points and session movement updates.
