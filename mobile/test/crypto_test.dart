import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:privatevault/core/crypto/crypto_service.dart';

void main() {
  test('AES-GCM file round trip and metadata unwrap', () async {
    final crypto = CryptoService();
    final dek = await crypto.generateKey();
    final wrappingKey = await crypto.generateKey();
    final source = File('${Directory.systemTemp.path}/privatevault-source.bin');
    await source.writeAsBytes(List<int>.generate(150000, (i) => i % 251));

    final encrypted = await crypto.encryptFile(source: source, dek: dek);
    final output = File('${Directory.systemTemp.path}/privatevault-output.bin');
    await crypto.decryptFile(
      encrypted: encrypted,
      dek: dek,
      outputPath: output.path,
    );

    expect(await output.readAsBytes(), await source.readAsBytes());

    final envelope = await crypto.encryptMetadata(
      originalFilename: 'private document.pdf',
      dek: dek,
    );
    final wrapped = await crypto.wrapKey(key: dek, wrappingKey: wrappingKey);
    final unwrapped = await crypto.unwrapKey(
      wrappedKey: wrapped,
      wrappingKey: wrappingKey,
    );
    expect(
      await crypto.decryptEncryptedString(
        encrypted: envelope.encryptedFilename,
        key: unwrapped,
      ),
      'private document.pdf',
    );

    await source.delete();
    await encrypted.delete();
    await output.delete();
  });

  test('wrong DEK rejects encrypted metadata', () async {
    final crypto = CryptoService();
    final dek = await crypto.generateKey();
    final wrongDek = await crypto.generateKey();
    final envelope = await crypto.encryptMetadata(
      originalFilename: 'secret.txt',
      dek: dek,
    );

    await expectLater(
      crypto.decryptEncryptedString(
        encrypted: envelope.encryptedFilename,
        key: wrongDek,
      ),
      throwsA(anything),
    );
  });

  test('corrupted ciphertext is rejected', () async {
    final crypto = CryptoService();
    final dek = await crypto.generateKey();
    final source = File('${Directory.systemTemp.path}/privatevault-tamper-source.bin');
    await source.writeAsBytes(List<int>.filled(70000, 42));
    final encrypted = await crypto.encryptFile(source: source, dek: dek);
    final bytes = await encrypted.readAsBytes();
    bytes[bytes.length - 1] ^= 1;
    await encrypted.writeAsBytes(bytes);

    await expectLater(
      crypto.decryptFile(
        encrypted: encrypted,
        dek: dek,
        outputPath: '${Directory.systemTemp.path}/privatevault-tamper-output.bin',
      ),
      throwsA(anything),
    );

    await source.delete();
    await encrypted.delete();
  });
}
