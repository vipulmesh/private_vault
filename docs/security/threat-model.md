# Threat Model

## Protected

- Original file bytes from MinIO and ordinary backend database fields.
- Original filenames and JSON metadata from the backend.
- File DEKs without possession of the Vault Key or a valid share password.
- Cross-user file access through ownership checks.
- Revoked or expired shares through backend validation.
- Ciphertext modification through AES-GCM authentication.

## Metadata leakage

The server still learns file size at object granularity, upload timing,
authenticated user identity, share creation timing, share access timing,
expiration and download counts.

## Browser risks

The recipient interface executes JavaScript. Browser extensions, compromised
devices, malicious pages or a compromised CDN can access decrypted plaintext.
Downloaded plaintext is outside server revocation control.

## Known limitations

- No independent security audit has been performed.
- Android KeyStore migration across device replacement is handled only through
  recovery, not automatic cryptographic migration.
- Revocation cannot erase downloaded copies.
- Download-limit enforcement is database-order dependent and not suitable for
  distributed high-contention use.
