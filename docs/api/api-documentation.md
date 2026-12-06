# API Documentation

Base path: `/api/v1`

## Authentication

- `POST /auth/register`
- `POST /auth/login`
- `POST /auth/logout`

Protected endpoints require `Authorization: Bearer <JWT>`.

## Files

- `POST /files/upload` multipart field `file`; encrypted metadata fields are optional legacy-compatible parameters.
- `GET /files`
- `GET /files/{id}`
- `GET /files/{id}/download`
- `DELETE /files/{id}`

## Vault and shares

- `PUT /vault/recovery`
- `GET /vault/recovery`
- `POST /files/{fileId}/shares`
- `GET /shares`
- `POST /shares/{shareId}/revoke`
- `GET /shares/public/{token}`
- `GET /shares/public/{token}/download`

## Activity

- `GET /activities`
- `GET /files/{fileId}/activities`
- `GET /shares/{shareId}/activities`
- `POST /shares/public/{token}/activity`

Public activity endpoints accept only allowlisted event names and are not proof of
successful recipient decryption.
