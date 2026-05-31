@echo off
setlocal

echo.
echo ================================
echo  UNIDEL Tracker Client Launcher
echo ================================
echo.

set "ROOT=%~dp0"
set "OPEN_TARGET=/"
if /I "%~1"=="admin" set "OPEN_TARGET=/admin/map"

set "EXE_PRIMARY=%ROOT%unidel-backend.exe"
set "EXE_ALT=%ROOT%backend\dist\unidel-backend.exe"

if exist "%EXE_PRIMARY%" goto run_portable
if exist "%EXE_ALT%" (
    set "EXE_PRIMARY=%EXE_ALT%"
    goto run_portable
)

echo [1/4] Checking Python...
python --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python is not installed and no portable executable was found.
    echo For zero-install client delivery, build a package using build_client_package.bat
    echo and send the generated dist_client folder to your client.
    pause
    exit /b 1
)

echo [2/4] Preparing backend environment...
cd /d "%ROOT%backend"

if not exist ".venv_client\Scripts\python.exe" (
    echo Creating isolated environment...
    python -m venv .venv_client
    if errorlevel 1 (
        echo ERROR: Failed to create Python virtual environment.
        pause
        exit /b 1
    )
)

call ".venv_client\Scripts\activate.bat"

echo [3/4] Checking dependencies...
set NEED_INSTALL=0
python -c "import flask, flask_sqlalchemy, flask_socketio, socketio, engineio, geopy, requests, dotenv, paho.mqtt.client" >nul 2>&1 || set NEED_INSTALL=1

if %NEED_INSTALL% equ 1 (
    echo Dependencies missing. Installing now...
    python -m pip install --disable-pip-version-check -q -r requirements.txt
    if errorlevel 1 (
        echo ERROR: Dependency installation failed.
        echo Run install.bat first, then start_client.bat.
        pause
        exit /b 1
    )
) else (
    echo Dependencies already installed.
)

echo [4/4] Starting web app...
echo Opening http://127.0.0.1:5000%OPEN_TARGET%
start "" "http://127.0.0.1:5000%OPEN_TARGET%"
echo.
echo Press Ctrl+C to stop the server.
echo.
python app.py

endlocal
exit /b 0

:run_portable
echo [1/2] Starting portable backend executable...
echo Opening http://127.0.0.1:5000%OPEN_TARGET%
start "" "http://127.0.0.1:5000%OPEN_TARGET%"
echo.
echo Press Ctrl+C to stop the server.
echo.
"%EXE_PRIMARY%"

endlocal
