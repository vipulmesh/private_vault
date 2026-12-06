@echo off
setlocal
title PrivateVault Recipient Web
call "%~dp0load-local-env.bat"

where node.exe >nul 2>&1
if errorlevel 1 (
  echo ERROR: Node.js is not installed.
  exit /b 1
)

cd /d "%~dp0..\..\recipient-web"
if not exist "node_modules" (
  echo Installing recipient dependencies...
  call npm install --ignore-scripts
  if errorlevel 1 exit /b 1
)
call npm test
if errorlevel 1 exit /b 1
set "PRIVATEVAULT_API_BASE=http://localhost:8080"
call npm start
