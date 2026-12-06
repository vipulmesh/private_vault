@echo off
setlocal
title PrivateVault Infrastructure
call "%~dp0load-local-env.bat"

if not defined POSTGRES_DB set "POSTGRES_DB=privatevault"
if not defined POSTGRES_USER set "POSTGRES_USER=privatevault"
if not defined POSTGRES_PASSWORD (
  echo ERROR: POSTGRES_PASSWORD is not configured. Create .env before starting.
  exit /b 1
)

echo Checking PostgreSQL service...
set "PGSERVICE="
for /f "tokens=2 delims=: " %%S in ('sc query state^= all ^| findstr /i "postgresql"') do (
  if not defined PGSERVICE set "PGSERVICE=%%S"
)
if not defined PGSERVICE (
  for /f "tokens=2 delims=: " %%S in ('sc query state^= all ^| findstr /i "postgres"') do (
    if not defined PGSERVICE set "PGSERVICE=%%S"
  )
)
if defined PGSERVICE (
  sc query "%PGSERVICE%" | findstr /i "RUNNING" >nul
  if errorlevel 1 (
    echo Starting PostgreSQL service.
    net start "%PGSERVICE%"
    if errorlevel 1 (
      echo ERROR: PostgreSQL service could not be started.
      exit /b 1
    )
  ) else (
    echo PostgreSQL service is already running.
  )
) else (
  echo WARNING: No PostgreSQL Windows service was detected.
)

set "PSQL="
where psql.exe >nul 2>&1
if not errorlevel 1 set "PSQL=psql"
if not defined PSQL (
  for /d %%D in ("C:\Program Files\PostgreSQL\*") do (
    if exist "%%D\bin\psql.exe" set "PSQL=%%D\bin\psql.exe"
  )
)
if defined PSQL (
  set "PGPASSWORD=%POSTGRES_PASSWORD%"
  "%PSQL%" -h 127.0.0.1 -p 5432 -U "%POSTGRES_USER%" -d postgres -tAc "SELECT 1" >nul 2>&1
  if errorlevel 1 (
    echo ERROR: PostgreSQL is not reachable or credentials are incorrect.
    exit /b 1
  )
  for /f "usebackq delims=" %%D in (`"%PSQL%" -h 127.0.0.1 -p 5432 -U "%POSTGRES_USER%" -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='%POSTGRES_DB%'"`) do set "DB_EXISTS=%%D"
  if not defined DB_EXISTS (
    "%PSQL%" -h 127.0.0.1 -p 5432 -U "%POSTGRES_USER%" -d postgres -c "CREATE DATABASE %POSTGRES_DB%;"
  ) else (
    echo PostgreSQL database %POSTGRES_DB% already exists.
  )
) else (
  echo WARNING: psql was not found. Database connectivity cannot be verified.
)

tasklist /FI "IMAGENAME eq minio.exe" | findstr /i "minio.exe" >nul
if not errorlevel 1 (
  echo MinIO is already running.
) else (
  if not defined MINIO_EXE (
    where minio.exe >nul 2>&1
    if not errorlevel 1 set "MINIO_EXE=minio.exe"
  )
  if not defined MINIO_EXE (
    echo ERROR: MinIO executable is missing.
    exit /b 1
  )
  if not defined MINIO_ROOT_USER set "MINIO_ROOT_USER=privatevault"
  if not defined MINIO_ROOT_PASSWORD (
    echo ERROR: MINIO_ROOT_PASSWORD is not configured.
    exit /b 1
  )
  if not defined MINIO_DATA_DIR set "MINIO_DATA_DIR=%PRIVATEVAULT_ROOT%\data\minio"
  if not exist "%MINIO_DATA_DIR%" mkdir "%MINIO_DATA_DIR%" >nul
  set "MINIO_ROOT_USER=%MINIO_ROOT_USER%"
  set "MINIO_ROOT_PASSWORD=%MINIO_ROOT_PASSWORD%"
  start "PrivateVault MinIO" cmd /k ""%MINIO_EXE%" server "%MINIO_DATA_DIR%" --console-address ":9001""
)

echo Waiting for MinIO health...
set "TRIES=0"
:waitminio
curl.exe -f -s http://127.0.0.1:9000/minio/health/live >nul 2>&1
if not errorlevel 1 (
  echo MinIO is healthy at http://127.0.0.1:9000
  exit /b 0
)
set /a TRIES+=1
if "%TRIES%"=="30" (
  echo ERROR: MinIO did not become healthy.
  exit /b 1
)
timeout /t 1 /nobreak >nul
goto waitminio
