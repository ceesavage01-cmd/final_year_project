@echo off
setlocal EnableExtensions EnableDelayedExpansion

echo.
echo ============================================
echo   UNIDEL Tracker - One-Time Installer
echo ============================================
echo.

set "ROOT=%~dp0"
set "BACKEND_DIR=%ROOT%backend"
set "PYTHON_CMD="

if not exist "%BACKEND_DIR%\requirements.txt" (
    echo ERROR: Could not find backend\requirements.txt
    echo Please run this installer from the project root folder.
    pause
    exit /b 1
)

echo [1/5] Checking Python...
where python >nul 2>&1
if not errorlevel 1 (
    set "PYTHON_CMD=python"
)

if not defined PYTHON_CMD (
    where py >nul 2>&1
    if not errorlevel 1 (
        set "PYTHON_CMD=py -3"
    )
)

if not defined PYTHON_CMD (
    echo Python is not installed. Attempting automatic install with winget...
    where winget >nul 2>&1
    if errorlevel 1 (
        echo ERROR: Python is missing and winget is not available.
        echo Install Python 3.10+ from https://www.python.org/downloads/windows/
        echo Then run install.bat again.
        pause
        exit /b 1
    )

    winget install --id Python.Python.3.12 -e --scope user --silent --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo ERROR: winget failed to install Python.
        echo Try installing Python manually, then rerun install.bat.
        pause
        exit /b 1
    )

    set "PY312=%LocalAppData%\Programs\Python\Python312\python.exe"
    set "PY313=%LocalAppData%\Programs\Python\Python313\python.exe"

    if exist "%PY313%" (
        set "PYTHON_CMD=%PY313%"
    )
    if not defined PYTHON_CMD if exist "%PY312%" (
        set "PYTHON_CMD=%PY312%"
    )
    if not defined PYTHON_CMD (
        where python >nul 2>&1
        if not errorlevel 1 (
            set "PYTHON_CMD=python"
        )
    )
)

if not defined PYTHON_CMD (
    echo ERROR: Could not locate Python after installation.
    echo Reopen this folder and rerun install.bat.
    pause
    exit /b 1
)

echo [2/5] Creating backend virtual environment...
cd /d "%BACKEND_DIR%"
if not exist ".venv_client\Scripts\python.exe" (
    %PYTHON_CMD% -m venv .venv_client
    if errorlevel 1 (
        echo ERROR: Failed to create virtual environment.
        pause
        exit /b 1
    )
)

echo [3/5] Activating environment...
call ".venv_client\Scripts\activate.bat"
if errorlevel 1 (
    echo ERROR: Failed to activate virtual environment.
    pause
    exit /b 1
)

echo [4/5] Installing backend dependencies...
python -m pip install --upgrade pip setuptools wheel
if errorlevel 1 (
    echo ERROR: Failed while upgrading pip tooling.
    pause
    exit /b 1
)

python -m pip install -r requirements.txt
if errorlevel 1 (
    echo ERROR: Failed to install project dependencies.
    pause
    exit /b 1
)

echo installed>"%ROOT%.client_install_complete"

echo [5/5] Installation complete.
echo.
echo Next step:
echo   - Double-click start_client.bat
echo.
echo Optional:
echo   - Admin page directly: start_client.bat admin
echo.
pause
exit /b 0
