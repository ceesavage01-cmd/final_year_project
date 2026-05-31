import json
import os
import signal
import subprocess
import sys
import time
import uuid
from pathlib import Path

import paho.mqtt.publish as publish
import requests


def _wait_for_http(url: str, timeout_seconds: int = 30) -> bool:
    deadline = time.time() + timeout_seconds
    while time.time() < deadline:
        try:
            response = requests.get(url, timeout=2)
            if response.status_code == 200:
                return True
        except requests.RequestException:
            pass
        time.sleep(0.25)
    return False


def main() -> int:
    workspace_root = Path(__file__).resolve().parents[1]
    backend_dir = workspace_root / "backend"
    backend_url = "http://127.0.0.1:5000"
    health_url = f"{backend_url}/api/health"

    db_path = backend_dir / "instance" / "unidel_tracker.db"
    topic = f"unidel/telemetry/smoke/{uuid.uuid4().hex}"

    env = os.environ.copy()
    env.update(
        {
            "APP_ENV": "production",
            "SECRET_KEY": "dev-secret",
            "DATABASE_URL": f"sqlite:///{db_path.as_posix()}",
            "MQTT_ENABLED": "true",
            "MQTT_BROKER_HOST": "test.mosquitto.org",
            "MQTT_BROKER_PORT": "1883",
            "MQTT_TOPIC": topic,
            "MQTT_QOS": "1",
        }
    )

    process = subprocess.Popen(
        [sys.executable, "app.py"],
        cwd=str(backend_dir),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )

    try:
        if not _wait_for_http(health_url, timeout_seconds=35):
            print("SMOKE_FAIL: backend did not become ready")
            return 1

        session_payload = {
            "user_id": "mqtt_smoke_user",
            "device_id": "mqtt_smoke_device",
            "activity_type": "football",
            "athlete_name": "MQTT Smoke Athlete",
        }
        session_resp = requests.post(f"{backend_url}/api/sessions", json=session_payload, timeout=8)
        session_resp.raise_for_status()
        session_id = session_resp.json()["session_id"]

        telemetry_payload = {
            "athlete_id": "mqtt_smoke_user",
            "athlete_name": "MQTT Smoke Athlete",
            "device_id": "mqtt_smoke_device",
            "sport": "football",
            "session_id": session_id,
            "locations": [
                {
                    "latitude": 5.6666,
                    "longitude": 6.2006,
                    "accuracy": 5.0,
                    "speed": 2.8,
                    "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                }
            ],
        }

        publish.single(
            topic,
            payload=json.dumps(telemetry_payload),
            hostname="test.mosquitto.org",
            port=1883,
            qos=1,
        )

        ingest_count = 0
        for _ in range(40):
            try:
                telemetry_resp = requests.get(
                    f"{backend_url}/api/sessions/{session_id}/telemetry", timeout=5
                )
                telemetry_resp.raise_for_status()
                ingest_count = int(telemetry_resp.json().get("count", 0))
                if ingest_count >= 1:
                    break
            except requests.RequestException:
                pass
            time.sleep(0.5)

        health = requests.get(health_url, timeout=5).json()
        result = {
            "topic": topic,
            "health_status": health.get("status"),
            "environment": health.get("environment"),
            "mqtt_enabled": health.get("mqtt_enabled"),
            "mqtt_connected": health.get("mqtt_connected"),
            "session_id": session_id,
            "ingest_count": ingest_count,
        }
        print(json.dumps(result, indent=2))

        if ingest_count < 1:
            print("SMOKE_FAIL: MQTT message was not ingested")
            return 2

        print("SMOKE_OK")
        return 0
    finally:
        if process.poll() is None:
            if os.name == "nt":
                process.send_signal(signal.CTRL_BREAK_EVENT)
                time.sleep(0.6)
            process.kill()
        try:
            if process.stdout:
                _ = process.stdout.read()
        except Exception:
            pass


if __name__ == "__main__":
    raise SystemExit(main())
