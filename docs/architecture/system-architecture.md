# System Architecture

PrivateVault consists of a Flutter Android client, Spring Boot API, PostgreSQL,
MinIO, and a stateless recipient web application.

```text
Flutter
  -> local AES-GCM encryption
  -> Spring Boot REST API
  -> PostgreSQL metadata / wrapped keys / activity
  -> MinIO encrypted objects

Recipient browser
  -> public share token
  -> Argon2id locally
  -> local AES-GCM decryption
```

Google Drive is accessed directly by Flutter with read-only OAuth authorization.
The downloaded plaintext is written temporarily to the device, encrypted locally,
uploaded to Spring/MinIO as ciphertext, and then deleted.
