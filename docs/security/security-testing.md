# Security Testing

## Automated tests

The Flutter suite verifies:

- AES-GCM file round trip across multiple chunks.
- Encrypted metadata round trip.
- Wrapped-key round trip.
- Incorrect DEK rejection.
- Corrupted ciphertext rejection.

The Spring suite verifies application startup and API authentication behavior.
The Spring test context uses H2 and mocks no real MinIO data.

## Interoperability

Flutter encryption and browser decryption use the same base64url and AES-GCM
encoding rules. Argon2id is fixed to Argon2 version 1.3, memory 65,536 KiB,
three iterations, one lane and a 32-byte output. Browser and Flutter salts are
stored as 16-byte base64url values.

Interoperability must be confirmed with a real browser download before release.
The recipient web page at `recipient-web/public/index.html` is intentionally
independent of PrivateVault authentication.

## Manual verification

1. Upload a text file in Flutter.
2. Inspect PostgreSQL: original filename and DEK must not appear as plaintext.
3. Inspect MinIO: objects must begin with `PVLT_AES`.
4. Download and decrypt through Flutter.
5. Modify a ciphertext byte and verify decryption is rejected.
6. Attempt another user's file ID and verify HTTP 404.
7. Create a share, open it in a browser, enter the password and download.
8. Revoke or expire the share and verify public access is denied.
