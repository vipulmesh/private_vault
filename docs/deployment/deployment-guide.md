# Deployment Guide

## Local infrastructure

Copy `.env.example` to `.env`, set every placeholder secret, and run:

```powershell
docker compose up -d postgres minio
docker compose ps
```

Start PostgreSQL and MinIO are required. Docker Compose is not yet independently
verified on this host.

## Full Docker stack

```powershell
docker compose up --build
```

Required environment variables:

- `POSTGRES_DB`
- `POSTGRES_USER`
- `POSTGRES_PASSWORD`
- `JWT_SECRET`, at least 32 characters
- `MINIO_ROOT_USER`
- `MINIO_ROOT_PASSWORD`
- `MINIO_BUCKET`
- `CORS_ALLOWED_ORIGINS`
- `GOOGLE_CLIENT_ID` for Flutter OAuth configuration

## Flutter

```powershell
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=GOOGLE_CLIENT_ID=<android-oauth-client-id>
```

Google OAuth credentials must come from Google Cloud Console. Android requires
the SHA-1/SHA-256 package signing configuration and matching OAuth Android client.
No OAuth credential should be committed to source.
