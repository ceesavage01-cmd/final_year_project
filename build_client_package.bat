@echo off
setlocal

echo.
echo =============================================
echo  UNIDEL Client Package Builder (No Install)
echo =============================================
echo.

set "ROOT=%~dp0"
set "BACKEND=%ROOT%backend"
set "BUILD_VENV=%BACKEND%\.venv_build"
set "DIST_DIR=%ROOT%dist_client\UNIDEL-Tracker-Client"
set "ZIP_PATH=%ROOT%dist_client\UNIDEL-Tracker-Client.zip"

where python >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python is required to build the portable package.
    pause
    exit /b 1
)

cd /d "%BACKEND%"

echo [1/6] Preparing build virtual environment...
if not exist "%BUILD_VENV%\Scripts\python.exe" (
    python -m venv "%BUILD_VENV%"
    if errorlevel 1 (
        echo ERROR: Failed to create build virtual environment.
        pause
        exit /b 1
    )
)

call "%BUILD_VENV%\Scripts\activate.bat"

echo [2/6] Installing build dependencies...
python -m pip install --disable-pip-version-check -q --upgrade pip
python -m pip install --disable-pip-version-check -q -r requirements.txt pyinstaller
if errorlevel 1 (
    echo ERROR: Failed to install build dependencies.
    pause
    exit /b 1
)

echo [3/6] Building backend executable (this can take a few minutes)...
if exist build rmdir /s /q build
if exist dist rmdir /s /q dist
if exist unidel-backend.spec del /q unidel-backend.spec

pyinstaller --clean --noconfirm --onefile --name unidel-backend ^
    --add-data "templates;templates" ^
    --add-data "static;static" ^
    --add-data "instance;instance" ^
    app.py

if errorlevel 1 (
    echo ERROR: PyInstaller build failed.
    pause
    exit /b 1
)

echo [4/6] Preparing deliverable folder...
cd /d "%ROOT%"
if exist "%DIST_DIR%" rmdir /s /q "%DIST_DIR%"
mkdir "%DIST_DIR%"

copy /y "%BACKEND%\dist\unidel-backend.exe" "%DIST_DIR%\unidel-backend.exe" >nul
copy /y "%ROOT%\start_client.bat" "%DIST_DIR%\start_client.bat" >nul
copy /y "%ROOT%\CLIENT_QUICKSTART.txt" "%DIST_DIR%\CLIENT_QUICKSTART.txt" >nul
if exist "%ROOT%\LOGIN_CREDENTIALS.txt" copy /y "%ROOT%\LOGIN_CREDENTIALS.txt" "%DIST_DIR%\LOGIN_CREDENTIALS.txt" >nul

echo [5/6] Creating zip package...
if exist "%ZIP_PATH%" del /q "%ZIP_PATH%"
powershell -NoProfile -Command "Compress-Archive -Path '%DIST_DIR%\*' -DestinationPath '%ZIP_PATH%' -Force"
if errorlevel 1 (
    echo ERROR: Failed to create zip package.
    pause
    exit /b 1
)

echo [6/6] Package ready:
echo   Folder: %DIST_DIR%
echo   Zip:    %ZIP_PATH%
echo.
echo Send the ZIP file to your client. They only need to unzip and run start_client.bat
pause
exit /b 0
