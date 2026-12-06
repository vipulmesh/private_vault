# PRIVATEVAULT - STEP 1

PrivateVault is a Flutter/Android and Spring Boot private file-storage application.
Step 1 provides account authentication and private file upload, listing, download,
and deletion. It does not implement client-side or end-to-end encryption.

## Architecture

- Android Flutter client
- Java 21 / Spring Boot REST backend
- PostgreSQL metadata database
- MinIO private object storage
- BCrypt passwords
- Stateless JWT access tokens
- Flyway database migrations

## Prerequisites

- Java 21
- Maven Wrapper (included)
- Flutter SDK
- Docker with Docker Compose

## Configure

Copy `.env.example` to `.env` and replace all placeholder secrets.
Never commit `.env`.

## Start PostgreSQL and MinIO

```powershell
docker compose up -d postgres minio
docker compose ps
docker compose logs -f postgres minio
```

MinIO console: `http://localhost:9001`

The backend automatically creates the configured private bucket on first upload.

## Run the backend

From the repository root:

```powershell
cd backend
$env:JAVA_HOME="C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot"
$env:PATH="$env:JAVA_HOME\bin;$env:PATH"
Copy-Item ..\.env.example .env -ErrorAction SilentlyContinue
.\mvnw.cmd spring-boot:run
```

Set the backend environment variables from `.env` before starting it. On
PowerShell, a sample session is:

```powershell
$env:DATABASE_URL="jdbc:postgresql://localhost:5432/privatevault"
$env:POSTGRES_USER="privatevault"
$env:POSTGRES_PASSWORD="replace-with-a-long-password"
$env:JWT_SECRET="replace-with-at-least-32-random-characters"
$env:MINIO_ENDPOINT="http://localhost:9000"
$env:MINIO_ROOT_USER="privatevault"
$env:MINIO_ROOT_PASSWORD="replace-with-a-long-password"
$env:MINIO_BUCKET="privatevault-files"
```

Backend health: `http://localhost:8080/actuator/health`

## Run the Flutter Android app

```powershell
cd mobile
flutter pub get
flutter run
```

The Android emulator uses `10.0.2.2` for host localhost by default. Override it
with:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

For a physical Android device, set `API_BASE_URL` to the development machine's
LAN IP and allow it through the host firewall.

## API

All endpoints are under `/api/v1`.

| Method | Endpoint | Authentication | Purpose |
|---|---|---|---|
| POST | `/auth/register` | No | Register a user |
| POST | `/auth/login` | No | Return a JWT |
| POST | `/auth/logout` | Yes | Discard-token instruction for the client |
| POST | `/files/upload` | Yes | Upload multipart field `file` |
| GET | `/files` | Yes | List the current user's files |
| GET | `/files/{id}` | Yes | Read owned file metadata |
| GET | `/files/{id}/download` | Yes | Stream the owned original file |
| DELETE | `/files/{id}` | Yes | Delete metadata and object |

Bearer format:

```text
Authorization: Bearer <accessToken>
```

Example registration:

```powershell
curl -X POST http://localhost:8080/api/v1/auth/register `
  -H "Content-Type: application/json" `
  -d '{\"username\":\"alice\",\"email\":\"alice@example.com\",\"password\":\"password123\"}'
```

Example login:

```powershell
curl -X POST http://localhost:8080/api/v1/auth/login `
  -H "Content-Type: application/json" `
  -d '{\"email\":\"alice@example.com\",\"password\":\"password123\"}'
```

Use the returned token for upload/list/download/delete. Logout is stateless:
the Flutter app deletes the token locally. JWT revocation before expiry is not
implemented in Step 1.

## Tests

```powershell
cd backend
$env:JAVA_HOME="C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot"
$env:PATH="$env:JAVA_HOME\bin;$env:PATH"
.\mvnw.cmd test

cd ..\mobile
flutter analyze
flutter test
```

## Stop services

```powershell
docker compose down
```

Add `-v` only when intentionally deleting PostgreSQL and MinIO data:

```powershell
docker compose down -v
```

## Remaining manual verification

- Docker availability and real PostgreSQL/MinIO startup
- Android emulator registration/login/upload/download/delete
- Cross-user access with two registered accounts