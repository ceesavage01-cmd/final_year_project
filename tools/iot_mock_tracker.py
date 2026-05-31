import argparse
import random
import time
from datetime import datetime, timezone

import requests


def create_session(base_url, athlete_id, athlete_name, sport, device_id, api_key):
    headers = {'Content-Type': 'application/json'}
    if api_key:
        headers['X-API-Key'] = api_key

    payload = {
        'user_id': athlete_id,
        'athlete_name': athlete_name,
        'device_id': device_id,
        'activity_type': sport,
    }
    response = requests.post(f"{base_url}/api/sessions", json=payload, headers=headers, timeout=15)
    response.raise_for_status()
    data = response.json()
    return data['session_id']


def send_point(base_url, session_id, lat, lng, speed, api_key):
    headers = {'Content-Type': 'application/json'}
    if api_key:
        headers['X-API-Key'] = api_key

    telemetry_payload = {
        'session_id': session_id,
        'locations': [
            {
                'latitude': lat,
                'longitude': lng,
                'accuracy': 6.0,
                'speed': speed,
                'timestamp': datetime.now(timezone.utc).isoformat(),
            }
        ],
    }
    response = requests.post(f"{base_url}/api/telemetry", json=telemetry_payload, headers=headers, timeout=15)
    response.raise_for_status()
    return response.json()


def stop_session(base_url, session_id, api_key):
    headers = {'Content-Type': 'application/json'}
    if api_key:
        headers['X-API-Key'] = api_key

    response = requests.put(
        f"{base_url}/api/sessions/{session_id}",
        json={'status': 'completed'},
        headers=headers,
        timeout=15,
    )
    response.raise_for_status()


def main():
    parser = argparse.ArgumentParser(description='Mock IoT tracker that streams telemetry to UNIDEL backend.')
    parser.add_argument('--base-url', default='http://127.0.0.1:5000', help='Backend base URL')
    parser.add_argument('--athlete-id', default='iot_device_01', help='Athlete/user ID')
    parser.add_argument('--athlete-name', default='IoT Device Tracker', help='Athlete display name')
    parser.add_argument('--sport', default='football', choices=['football', 'athletics', 'basketball'], help='Sport mode')
    parser.add_argument('--device-id', default='esp32_mock_01', help='Device identifier')
    parser.add_argument('--api-key', default='', help='X-API-Key when API auth is enabled')
    parser.add_argument('--points', type=int, default=30, help='Number of telemetry points to send')
    parser.add_argument('--interval', type=float, default=2.0, help='Seconds between points')
    args = parser.parse_args()

    lat = 5.6650
    lng = 6.1995

    session_id = create_session(
        base_url=args.base_url,
        athlete_id=args.athlete_id,
        athlete_name=args.athlete_name,
        sport=args.sport,
        device_id=args.device_id,
        api_key=args.api_key,
    )
    print(f"Session created: {session_id}")

    try:
        for i in range(args.points):
            lat += (random.random() - 0.5) * 0.00012
            lng += (random.random() - 0.5) * 0.00012
            speed = round(1.5 + random.random() * 4.5, 2)
            result = send_point(args.base_url, session_id, lat, lng, speed, args.api_key)
            print(f"[{i + 1}/{args.points}] sent, processed={result.get('processed')}, rejected={result.get('rejected')}")
            time.sleep(args.interval)
    finally:
        stop_session(args.base_url, session_id, args.api_key)
        print('Session completed.')


if __name__ == '__main__':
    main()
