# Key Management

The Vault Key is generated once by the Flutter application and stored through
`flutter_secure_storage` with Android encrypted shared preferences. Android
platform storage protects it using Android Keystore-backed mechanisms. The key
is application-managed and is never sent to the backend.

The recovery workflow stores a random 32-byte recovery secret on the device,
but the server is not capable of reconstructing the Vault Key. For recovery,
the client derives a wrapping key from the recovery secret and stores an
AES-GCM-wrapped Vault Key in PostgreSQL:

```text
recovery secret + random salt -> Argon2id -> wrapping key
Vault Key -> AES-GCM -> wrapped Vault Key
```

On another device, the recovery secret and recovery backup are required.
Android Keystore material does not migrate across reinstallation or device
replacement. Losing both the local Vault Key and recovery secret makes existing
files unrecoverable.
