@echo off
setlocal
title PrivateVault Spring Boot
call "%~dp0load-local-env.bat"

set "JAVA21=C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot"
if exist "%JAVA21%\bin\java.exe" (
  set "JAVA_HOME=%JAVA21%"
  set "PATH=%JAVA_HOME%\bin;%PATH%"
) else (
  echo WARNING: JDK 21 was not found in the known Eclipse Adoptium location.
)

if not defined JWT_SECRET (
  echo ERROR: JWT_SECRET is not configured in .env.
  exit /b 1
)
if not defined POSTGRES_PASSWORD (
  echo ERROR: POSTGRES_PASSWORD is not configured in .env.
  exit /b 1
)
if not defined MINIO_ROOT_USER set "MINIO_ROOT_USER=privatevault"
if not defined MINIO_ROOT_PASSWORD (
  echo ERROR: MINIO_ROOT_PASSWORD is not configured in .env.
  exit /b 1
)

cd /d "%~dp0..\..\backend"
call mvnw.cmd spring-boot:run -Dspring-boot.run.profiles=local
