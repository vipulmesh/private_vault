@echo off
setlocal
title PrivateVault Windows Environment Check

call "%~dp0load-local-env.bat"
set "FAILED=0"

echo [Java]
set "JAVA21=C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot"
if exist "%JAVA21%\bin\java.exe" (
  echo OK: JDK 21 found at %JAVA21%
) else (
  java -version >nul 2>&1
  if errorlevel 1 (
    echo MISSING: Java 21
    set "FAILED=1"
  ) else (
    echo WARNING: JDK 21 not found in the known Eclipse Adoptium location.
    java -version
  )
)

echo [Flutter]
where flutter.bat >nul 2>&1
if errorlevel 1 (echo MISSING: Flutter & set "FAILED=1") else (where flutter.bat & flutter --version)

echo [Dart]
where dart.bat >nul 2>&1
if errorlevel 1 (echo MISSING: Dart & set "FAILED=1") else (where dart.bat)

echo [Maven]
if exist "%~dp0..\..\backend\mvnw.cmd" (echo OK: Maven Wrapper) else (echo MISSING: backend\mvnw.cmd & set "FAILED=1")

echo [Node/npm]
where node.exe >nul 2>&1
if errorlevel 1 (echo MISSING: Node.js & set "FAILED=1") else (node --version)
where npm.cmd >nul 2>&1
if errorlevel 1 (echo MISSING: npm & set "FAILED=1") else (npm --version)

echo [PostgreSQL]
sc query state= all | findstr /i "postgres" >nul
if errorlevel 1 (
  where psql.exe >nul 2>&1
  if errorlevel 1 (echo MISSING: PostgreSQL & set "FAILED=1") else (where psql.exe)
) else (
  sc query state= all | findstr /i "postgres"
)

echo [MinIO]
if defined MINIO_EXE (
  if exist "%MINIO_EXE%" (echo OK: %MINIO_EXE%) else (echo MISSING: MINIO_EXE points to no file & set "FAILED=1")
) else (
  where minio.exe >nul 2>&1
  if errorlevel 1 (echo MISSING: MinIO executable & set "FAILED=1") else (where minio.exe)
)

echo [Required ports]
for %%P in (5432 9000 8080 8081) do (
  curl.exe -s -o nul http://127.0.0.1:%%P/ 2>nul
  if errorlevel 1 (echo Port %%P: not responding) else (echo Port %%P: responding)
)

if "%FAILED%"=="1" (
  echo.
  echo One or more required dependencies are missing.
  exit /b 1
)
echo.
echo Environment check passed.
exit /b 0
