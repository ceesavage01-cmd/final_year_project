@echo off
REM UNIDEL Activity Tracker - Windows Startup Script
echo.
echo ================================
echo  UNIDEL Activity Tracker 1.0.0
echo ================================
echo.

REM Colors (Windows 10+)
setlocal enabledelayedexpansion
set RUN_NGROK=false
set RUN_WEB_ONLY=false
if /I "%1"=="ngrok" set RUN_NGROK=true
if /I "%1"=="web" set RUN_WEB_ONLY=true
if /I "%1"=="client" set RUN_WEB_ONLY=true

echo [1/4] Checking Python installation...
python --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python not found. Please install Python 3.8+
    pause
    exit /b 1
)
echo OK - Python found

echo [2/4] Preparing Flask Backend...
cd backend

if not exist venv (
    echo Creating virtual environment...
    python -m venv venv
)

call venv\Scripts\activate.bat

set NEED_INSTALL=0
python -c "import flask, flask_sqlalchemy, flask_socketio, socketio, engineio, geopy, requests, dotenv" >nul 2>&1 || set NEED_INSTALL=1

if %NEED_INSTALL% equ 1 (
    echo Installing Python dependencies...
    pip install -q -r requirements.txt
) else (
    echo Python dependencies already installed.
)

echo Starting Flask server (http://localhost:5000)...
start "" python app.py
timeout /t 3 >nul
start "" "http://127.0.0.1:5000/"

if /I "%RUN_NGROK%"=="true" (
    echo [3/4] Starting ngrok tunnel...
    where ngrok >nul 2>&1
    if errorlevel 1 (
        echo ERROR: ngrok not found in PATH. Please install ngrok and add it to PATH.
        goto end
    )

    start "ngrok" cmd /k "cd /d %~dp0 && ngrok http 5000 --log=stdout"
    timeout /t 3 >nul
    echo Opening admin dashboard...
    start "" "http://127.0.0.1:5000/admin/map"
    goto end
)

if /I "%RUN_WEB_ONLY%"=="true" (
    echo [3/4] Web-only mode selected. Skipping Flutter startup.
    goto end
)

echo [3/4] Setting up Flutter Frontend...
cd ..\frontend\unidel_tracker

where flutter >nul 2>&1
if errorlevel 1 (
    echo Flutter not found. Running backend web app only.
    echo Tip: use start_client.bat for client delivery.
    goto end
)

if not exist .dart_tool\package_config.json (
    echo Installing Flutter dependencies...
    flutter pub get
) else (
    echo Flutter dependencies already resolved.
)

echo.
echo ================================
echo  Starting Mobile Application
echo ================================
echo.
echo Features:
echo   * Real-time location tracking
echo   * Offline capability with sync
echo   * Battery-aware polling
echo   * Geofence detection
echo   * Cloud synchronization
echo.

set FLUTTER_DEVICE=windows
flutter run -d %FLUTTER_DEVICE%

:end
pause
