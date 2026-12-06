@echo off
setlocal
title PrivateVault Flutter
call "%~dp0load-local-env.bat"

where flutter.bat >nul 2>&1
if errorlevel 1 (
  echo ERROR: Flutter is not installed or not in PATH.
  exit /b 1
)

cd /d "%~dp0..\..\mobile"
call flutter pub get
if errorlevel 1 exit /b 1
call flutter devices

set "API_BASE=http://10.0.2.2:8080"
if /i "%~1"=="windows" set "API_BASE=http://localhost:8080"
if /i "%~1"=="physical" (
  set "API_BASE="
  set /p API_BASE="Enter Windows host LAN URL (for example http://192.168.1.10:8080): "
)
if not defined API_BASE (
  echo ERROR: Physical device API URL was not provided.
  exit /b 1
)

call flutter run --dart-define=API_BASE_URL=%API_BASE%
