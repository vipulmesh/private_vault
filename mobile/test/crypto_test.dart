import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:privatevault/core/crypto/crypto_service.dart';
import 'package:cryptography/cryptography.dart';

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

  test('truncated v2 file is rejected', () async {
    final crypto = CryptoService();
    final dek = await crypto.generateKey();
    final source =
        File('${Directory.systemTemp.path}/privatevault-truncate-source.bin');
    await source.writeAsBytes(List<int>.filled(140000, 7));
    final encrypted = await crypto.encryptFile(source: source, dek: dek);
    final bytes = await encrypted.readAsBytes();
    await encrypted.writeAsBytes(bytes.sublist(0, bytes.length - 30));

    await expectLater(
      crypto.decryptFile(
        encrypted: encrypted,
        dek: dek,
        outputPath:
            '${Directory.systemTemp.path}/privatevault-truncate-output.bin',
      ),
      throwsA(anything),
    );

    await source.delete();
    await encrypted.delete();
  });

  test('empty v2 file round trips', () async {
    final crypto = CryptoService();
    final dek = await crypto.generateKey();
    final source =
        File('${Directory.systemTemp.path}/privatevault-empty-source.bin');
    await source.writeAsBytes(<int>[]);
    final encrypted = await crypto.encryptFile(source: source, dek: dek);
    final output =
        File('${Directory.systemTemp.path}/privatevault-empty-output.bin');

    await crypto.decryptFile(
      encrypted: encrypted,
      dek: dek,
      outputPath: output.path,
    );
    expect(await output.length(), 0);

    await source.delete();
    await encrypted.delete();
    await output.delete();
  });

  test('v1 file format remains readable', () async {
    final crypto = CryptoService();
    final aes = AesGcm.with256bits();
    final dek = await aes.newSecretKey();
    final plaintext = Uint8List.fromList(List<int>.filled(1000, 19));
    final nonce = Uint8List.fromList(List<int>.filled(12, 3));
    final box = await aes.encrypt(
      plaintext,
      secretKey: dek,
      nonce: nonce,
    );
    final header = Uint8List(16);
    header.setRange(0, 8, 'PVLT_AES'.codeUnits);
    ByteData.sublistView(header).setUint32(8, 1, Endian.little);
    ByteData.sublistView(header).setUint32(12, 65536, Endian.little);
    final length = Uint8List(4);
    ByteData.sublistView(length).setUint32(0, plaintext.length, Endian.little);
    final v1 = Uint8List.fromList([
      ...header,
      ...nonce,
      ...length,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
    final encrypted =
        File('${Directory.systemTemp.path}/privatevault-v1-test.pvlt');
    await encrypted.writeAsBytes(v1);
    final output =
        File('${Directory.systemTemp.path}/privatevault-v1-output.bin');

    await crypto.decryptFile(
      encrypted: encrypted,
      dek: dek,
      outputPath: output.path,
    );
    expect(await output.readAsBytes(), plaintext);

    await encrypted.delete();
    await output.delete();
  });
}
