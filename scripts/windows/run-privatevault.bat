@echo off
setlocal
title PrivateVault Local Launcher
call "%~dp0check-environment.bat"
if errorlevel 1 exit /b 1

start "PrivateVault Infrastructure" cmd /k call "%~dp0start-infrastructure.bat"
timeout /t 5 /nobreak >nul

start "PrivateVault Backend" cmd /k call "%~dp0start-backend.bat"
timeout /t 8 /nobreak >nul

start "PrivateVault Recipient" cmd /k call "%~dp0start-recipient-web.bat"

echo Starting Flutter device selection.
call "%~dp0start-mobile.bat" emulator
