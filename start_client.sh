#!/bin/bash
set -e

echo
printf '%s
' '================================' ' UNIDEL Tracker Client Launcher ' '================================'
echo

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
OPEN_TARGET="/"
if [[ "$1" == "admin" ]]; then
  OPEN_TARGET="/admin/map"
fi

echo "[1/4] Checking Python..."
if ! command -v python3 >/dev/null 2>&1; then
  echo "ERROR: python3 is required."
  exit 1
fi

echo "[2/4] Preparing backend environment..."
cd "$ROOT_DIR/backend"

if [[ ! -x ".venv_client/bin/python" ]]; then
  echo "Creating isolated environment..."
  python3 -m venv .venv_client
fi

source .venv_client/bin/activate

echo "[3/4] Installing or updating dependencies..."
python -m pip install --disable-pip-version-check -q -r requirements.txt

echo "[4/4] Starting web app..."
URL="http://127.0.0.1:5000${OPEN_TARGET}"
echo "Opening ${URL}"
if command -v xdg-open >/dev/null 2>&1; then
  xdg-open "$URL" >/dev/null 2>&1 || true
elif command -v open >/dev/null 2>&1; then
  open "$URL" >/dev/null 2>&1 || true
fi

echo
printf '%s
' 'Press Ctrl+C to stop the server.'
echo
python app.py
