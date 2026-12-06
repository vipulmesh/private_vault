# Test Report

## Automated verification

- Backend Maven tests: pass in the H2 test context.
- Flutter static analysis: pass.
- Flutter tests: pass, including AES-GCM round trip, wrong-key rejection,
  corrupted ciphertext rejection, truncation rejection, empty-file round trip,
  and v1 compatibility.
- Recipient web JavaScript and real browser interoperability: not yet verified.
- Docker Compose startup: not verified on this host.
- Google OAuth and real Drive import: not verified without OAuth credentials.
- Real PostgreSQL/MinIO integration: not yet verified on this host.
- Concurrent download-limit stress test: not executed.

## Known manual acceptance items

Actual Android registration, encrypted upload/download, cross-user access,
Google Drive authorization and import, recipient browser decryption, share
revocation, and logout revocation require live infrastructure and manual testing.
