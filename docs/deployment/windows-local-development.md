# Windows 11 Local Development (No Docker)

## Required software

Already found on this machine:

- JDK 21 at `C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot`
- Flutter 3.32.8
- Dart 3.8.1
- Node.js 24.11.1
- npm 11.6.2
- Maven Wrapper in `backend\mvnw.cmd`

Missing:

- PostgreSQL Windows server and `psql`
- MinIO executable

Official downloads:

- PostgreSQL: https://www.postgresql.org/download/windows/
- MinIO: https://min.io/download#/windows
- Java 21: https://adoptium.net/temurin/releases/?version=21
- Flutter: https://docs.flutter.dev/get-started/install/windows

## Configure

Copy `.env.example` to `.env` and replace placeholders. Never commit `.env`.

Minimum values:

```text
POSTGRES_DB=privatevault
POSTGRES_USER=<existing PostgreSQL role>
POSTGRES_PASSWORD=<database password>
JWT_SECRET=<at least 32 random characters>
MINIO_ROOT_USER=<local MinIO access key>
MINIO_ROOT_PASSWORD=<local MinIO secret key>
MINIO_BUCKET=privatevault-files
MINIO_DATA_DIR=C:\PrivateVault\minio
MINIO_EXE=C:\tools\minio.exe
```

Set `MINIO_EXE` only if MinIO is not already in `PATH`.

## PostgreSQL setup

Install PostgreSQL, create a role/database only if they do not already exist, and
preserve existing data. For a new local database:

```bat
psql -U postgres -h 127.0.0.1 -d postgres
CREATE ROLE privatevault LOGIN PASSWORD '<local-password>';
CREATE DATABASE privatevault OWNER privatevault;
```

Use a real password in `.env`; do not paste it into source control or logs.

## MinIO setup

Download `minio.exe`, set `MINIO_EXE`, and run:

```bat
scripts\windows\start-infrastructure.bat
```

The backend creates the configured bucket on the first upload if MinIO permits
it. The bucket can also be created in the MinIO console at
`http://localhost:9001`.

## Start services

Environment check:

```bat
scripts\windows\check-environment.bat
```

Start PostgreSQL and MinIO:

```bat
scripts\windows\start-infrastructure.bat
```

Start backend:

```bat
scripts\windows\start-backend.bat
```

Start recipient web:

```bat
scripts\windows\start-recipient-web.bat
```

Start Flutter for Android emulator:

```bat
scripts\windows\start-mobile.bat emulator
```

Start Flutter for Windows:

```bat
scripts\windows\start-mobile.bat windows
```

Start for a physical Android device and enter the Windows LAN URL when prompted:

```bat
scripts\windows\start-mobile.bat physical
```

One-command launcher:

```bat
scripts\windows\run-privatevault.bat
```

## Service URLs

- Backend: `http://localhost:8080`
- Backend health: `http://localhost:8080/actuator/health`
- PostgreSQL: `127.0.0.1:5432`
- MinIO API: `http://localhost:9000`
- MinIO console: `http://localhost:9001`
- Recipient web: `http://localhost:8081`

Flutter Android emulator API: `http://10.0.2.2:8080`
