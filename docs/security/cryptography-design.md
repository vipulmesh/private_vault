# Cryptography Design

## Algorithms

- File and key wrapping: AES-256-GCM.
- Password-based key derivation: Argon2id version 1.3.
- Random values: `Random.secure` in Flutter and `SecureRandom` in Spring.
- Local key protection: Android Keystore-backed `flutter_secure_storage`.

## Parameters

- AES-GCM nonce: 12 bytes, independently random per encryption operation.
- AES-GCM tag: 16 bytes.
- Chunk size: 65,536 plaintext bytes.
- Argon2id memory: 65,536 KiB.
- Argon2id iterations: 3.
- Argon2id parallelism: 1.
- Argon2id output: 32 bytes.
- Argon2id salt: 16 bytes.

## Key hierarchy

```text
Recovery/Sharing password
  -> Argon2id
  -> 256-bit wrapping key
  -> AES-GCM
  -> wrapped Vault Key or wrapped DEK

Vault Key (VK)
  -> AES-GCM
  -> wrapped file Data Encryption Key (DEK)

DEK
  -> AES-GCM chunk encryption
  -> ciphertext
```

Every file has a random 256-bit DEK. Every file ciphertext is stored in chunks.
Each chunk has a random nonce and AES-GCM authentication tag. The DEK is wrapped
by the Vault Key. The encrypted filename and metadata are encrypted with the DEK.

This implementation is not presented as a formal zero-knowledge or audited system.
