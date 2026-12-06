import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'crypto_service.dart';

class VaultKeyService {
  VaultKeyService({
    FlutterSecureStorage? storage,
    CryptoService? crypto,
  })  : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _crypto = crypto ?? CryptoService();

  static const _vaultKeyStorage = 'privatevault_vault_key_v1';
  static const _recoveryKeyStorage = 'privatevault_recovery_key_v1';

  final FlutterSecureStorage _storage;
  final CryptoService _crypto;

  Future<SecretKey> getOrCreateVaultKey() async {
    final stored = await _storage.read(key: _vaultKeyStorage);
    if (stored != null && stored.isNotEmpty) {
      final bytes = base64Url.decode(_padded(stored));
      return SecretKey(bytes);
    }
    final key = await _crypto.generateKey();
    await _storage.write(
      key: _vaultKeyStorage,
      value: _crypto.base64UrlEncode(await key.extractBytes()),
    );
    return key;
  }

  Future<String> getOrCreateRecoveryKey() async {
    final stored = await _storage.read(key: _recoveryKeyStorage);
    if (stored != null && stored.isNotEmpty) return stored;
    final recovery = _crypto.base64UrlEncode(_crypto.randomBytes(32));
    await _storage.write(key: _recoveryKeyStorage, value: recovery);
    return recovery;
  }

  Future<void> clear() async {
    await _storage.delete(key: _vaultKeyStorage);
  }

  String _padded(String value) {
    final pad = (4 - value.length % 4) % 4;
    return '$value${'=' * pad}';
  }
}
