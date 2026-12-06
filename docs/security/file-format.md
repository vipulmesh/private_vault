# Encrypted File Format

Format identifier: `PVLT-AES-GCM-V1`

```text
8 bytes  ASCII "PVLT_AES"
4 bytes  format version, little-endian uint32 = 1
4 bytes  chunk size, little-endian uint32 = 65536
Repeated chunks:
  12 bytes random AES-GCM nonce
  4 bytes plaintext/chunk length, little-endian uint32
  N bytes ciphertext
  16 bytes AES-GCM authentication tag
```

The ciphertext and tag are not interchangeable with secretstream and must use
the same 12-byte nonce, AES-256 key, and 16-byte tag representation.

Wrapped keys and encrypted metadata use base64url encoding without padding.
A wrapped-key envelope is:

```text
12-byte nonce || 32-byte ciphertext || 16-byte tag
```

Encrypted filename and metadata envelopes use:

```text
12-byte nonce || ciphertext || 16-byte tag
```
