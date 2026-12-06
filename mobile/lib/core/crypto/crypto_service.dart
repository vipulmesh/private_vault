import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:argon2/argon2.dart';
import 'package:cryptography/cryptography.dart';

class VaultEnvelope {
  VaultEnvelope({
    required this.encryptedFilename,
    required this.encryptedMetadata,
    required this.wrappedDek,
  });

  final String encryptedFilename;
  final String encryptedMetadata;
  final String wrappedDek;
}

class CryptoService {
  static const formatMagic = 'PVLT_AES';
  static const formatVersion = 2;
  static const chunkSize = 64 * 1024;
  static const argonMemory = 64 * 1024;
  static const argonIterations = 3;
  static const argonLanes = 1;

  final AesGcm _aes = AesGcm.with256bits();
  final Random _random = Random.secure();

  Future<SecretKey> generateKey() => _aes.newSecretKey();

  Uint8List randomBytes(int length) {
    return Uint8List.fromList(
      List<int>.generate(length, (_) => _random.nextInt(256)),
    );
  }

  Uint8List nonceForChunk(int chunkIndex) {
    final nonce = randomBytes(12);
    if (nonce.length != 12) {
      throw StateError('Invalid AES-GCM nonce length');
    }
    return nonce;
  }

  Future<Uint8List> deriveArgon2Id({
    required String password,
    required Uint8List salt,
  }) async {
    if (salt.length != 16) {
      throw ArgumentError('Argon2id salt must be 16 bytes');
    }
    final parameters = Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      salt,
      iterations: argonIterations,
      memory: argonMemory,
      lanes: argonLanes,
      version: Argon2Parameters.ARGON2_VERSION_13,
    );
    final generator = Argon2BytesGenerator();
    generator.init(parameters);
    final result = Uint8List(32);
    generator.generateBytes(
      utf8.encode(password),
      result,
      0,
      result.length,
    );
    return result;
  }

  Future<String> wrapKey({
    required SecretKey key,
    required SecretKey wrappingKey,
  }) async {
    final nonce = randomBytes(12);
    final box = await _aes.encrypt(
      await key.extractBytes(),
      secretKey: wrappingKey,
      nonce: nonce,
    );
    final envelope = Uint8List(12 + box.cipherText.length + box.mac.bytes.length);
    envelope.setRange(0, 12, nonce);
    envelope.setRange(12, 12 + box.cipherText.length, box.cipherText);
    envelope.setRange(
      12 + box.cipherText.length,
      envelope.length,
      box.mac.bytes,
    );
    return base64UrlEncode(envelope);
  }

  Future<SecretKey> unwrapKey({
    required String wrappedKey,
    required SecretKey wrappingKey,
  }) async {
    final envelope = base64Url.decode(paddedBase64(wrappedKey));
    if (envelope.length < 12 + 16 + 32) {
      throw ArgumentError('Invalid wrapped key');
    }
    final nonce = envelope.sublist(0, 12);
    final ciphertextAndTag = envelope.sublist(12);
    if (ciphertextAndTag.length != 32 + 16) {
      throw ArgumentError('Invalid wrapped key length');
    }
    final ciphertext = ciphertextAndTag.sublist(0, 32);
    final mac = ciphertextAndTag.sublist(32);
    final clear = await _aes.decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
      secretKey: wrappingKey,
    );
    return SecretKey(clear);
  }

  Future<File> encryptFile({
    required File source,
    required SecretKey dek,
  }) async {
    final encrypted = File(
      '${source.path}.privatevault-cipher',
    );
    final sink = encrypted.openWrite();
    final plaintextSize = await source.length();
    final chunkCount =
        (plaintextSize / chunkSize).ceil();
    final header = Uint8List(28);
    header.setRange(0, 8, formatMagic.codeUnits);
    ByteData.sublistView(header).setUint32(8, formatVersion, Endian.little);
    ByteData.sublistView(header).setUint32(12, chunkSize, Endian.little);
    ByteData.sublistView(header).setUint32(16, chunkCount, Endian.little);
    ByteData.sublistView(header).setUint64(20, plaintextSize, Endian.little);
    sink.add(header);

    var chunkIndex = 0;
    await for (final chunk in source.openRead()) {
      final nonce = nonceForChunk(chunkIndex++);
      final box = await _aes.encrypt(
        chunk,
        secretKey: dek,
        nonce: nonce,
        aad: _chunkAad(chunkIndex - 1, chunkCount, plaintextSize),
      );
      sink.add(nonce);
      sink.add(_uint32(chunk.length));
      sink.add(box.cipherText);
      sink.add(box.mac.bytes);
    }
    await sink.close();
    return encrypted;
  }

  Future<File> decryptFile({
    required File encrypted,
    required SecretKey dek,
    required String outputPath,
  }) async {
    final headerPrefix = await _readRange(encrypted, 0, 16);
    if (headerPrefix == null ||
        headerPrefix.length != 16 ||
        String.fromCharCodes(headerPrefix.sublist(0, 8)) != formatMagic) {
      throw ArgumentError('Missing or invalid encrypted file header');
    }
    final version = _readUint32(headerPrefix, 8);
    if (version == 1) {
      return _decryptV1(
        encrypted: encrypted,
        dek: dek,
        outputPath: outputPath,
      );
    }
    if (version != 2) {
      throw ArgumentError('Unsupported encrypted file version');
    }
    final fullHeader = await _readRange(encrypted, 0, 28);
    if (fullHeader == null || fullHeader.length != 28) {
      throw StateError('Truncated encrypted file header');
    }
    final declaredChunkSize = _readUint32(fullHeader, 12);
    final chunkCount = _readUint32(fullHeader, 16);
    final plaintextSize = _readUint64(fullHeader, 20);
    if (declaredChunkSize != chunkSize) {
      throw ArgumentError('Unsupported encrypted chunk size');
    }

    final output = File(outputPath);
    final sink = output.openWrite();
    var offset = 28;
    var decryptedSize = 0;
    var chunkIndex = 0;
    while (offset < await encrypted.length()) {
      final prefix = await _readRange(encrypted, offset, 16);
      if (prefix == null || prefix.length != 16) {
        throw StateError('Truncated encrypted file');
      }
      final nonce = prefix.sublist(0, 12);
      final cipherLength = _readUint32(prefix, 12);
      offset += 16;
      if (cipherLength < 0 || cipherLength > chunkSize) {
        throw StateError('Invalid encrypted chunk length');
      }
      final cipherAndMac = await _readRange(
        encrypted,
        offset,
        cipherLength + 16,
      );
      if (cipherAndMac == null || cipherAndMac.length != cipherLength + 16) {
        throw StateError('Truncated encrypted chunk');
      }
      offset += cipherLength + 16;
      final ciphertext = cipherAndMac.sublist(0, cipherLength);
      final mac = cipherAndMac.sublist(cipherLength);
      final clear = await _aes.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
        secretKey: dek,
        aad: _chunkAad(chunkIndex, chunkCount, plaintextSize),
      );
      chunkIndex++;
      decryptedSize += clear.length;
      sink.add(clear);
    }
    if (chunkIndex != chunkCount || decryptedSize != plaintextSize) {
      await sink.close();
      throw StateError('Truncated or incomplete encrypted file');
    }
    await sink.close();
    return output;
  }

  Future<File> _decryptV1({
    required File encrypted,
    required SecretKey dek,
    required String outputPath,
  }) async {
    final fullHeader = await _readRange(encrypted, 0, 16);
    if (fullHeader == null || fullHeader.length != 16) {
      throw StateError('Truncated encrypted file header');
    }
    final declaredChunkSize = _readUint32(fullHeader, 12);
    if (declaredChunkSize != chunkSize) {
      throw ArgumentError('Unsupported encrypted chunk size');
    }
    final output = File(outputPath);
    final sink = output.openWrite();
    var offset = 16;
    while (offset < await encrypted.length()) {
      final prefix = await _readRange(encrypted, offset, 16);
      if (prefix == null || prefix.length != 16) {
        throw StateError('Truncated encrypted file');
      }
      final nonce = prefix.sublist(0, 12);
      final cipherLength = _readUint32(prefix, 12);
      offset += 16;
      if (cipherLength > chunkSize) {
        throw StateError('Invalid encrypted chunk length');
      }
      final cipherAndMac = await _readRange(
        encrypted,
        offset,
        cipherLength + 16,
      );
      if (cipherAndMac == null ||
          cipherAndMac.length != cipherLength + 16) {
        throw StateError('Truncated encrypted chunk');
      }
      offset += cipherLength + 16;
      final clear = await _aes.decrypt(
        SecretBox(
          cipherAndMac.sublist(0, cipherLength),
          nonce: nonce,
          mac: Mac(cipherAndMac.sublist(cipherLength)),
        ),
        secretKey: dek,
      );
      sink.add(clear);
    }
    await sink.close();
    return output;
  }

  Future<VaultEnvelope> encryptMetadata({
    required String originalFilename,
    required SecretKey dek,
  }) async {
    final filenameNonce = randomBytes(12);
    final filenameBox = await _aes.encrypt(
      utf8.encode(originalFilename),
      secretKey: dek,
      nonce: filenameNonce,
    );
    final encryptedFilename = Uint8List(
      12 + filenameBox.cipherText.length + filenameBox.mac.bytes.length,
    );
    encryptedFilename.setRange(0, 12, filenameNonce);
    encryptedFilename.setRange(
      12,
      12 + filenameBox.cipherText.length,
      filenameBox.cipherText,
    );
    encryptedFilename.setRange(
      12 + filenameBox.cipherText.length,
      encryptedFilename.length,
      filenameBox.mac.bytes,
    );

    final metadataNonce = randomBytes(12);
    final metadataJson = jsonEncode({
      'name': originalFilename,
      'version': formatVersion,
    });
    final metadataBox = await _aes.encrypt(
      utf8.encode(metadataJson),
      secretKey: dek,
      nonce: metadataNonce,
    );
    final encryptedMetadata = Uint8List(
      12 + metadataBox.cipherText.length + metadataBox.mac.bytes.length,
    );
    encryptedMetadata.setRange(0, 12, metadataNonce);
    encryptedMetadata.setRange(
      12,
      12 + metadataBox.cipherText.length,
      metadataBox.cipherText,
    );
    encryptedMetadata.setRange(
      12 + metadataBox.cipherText.length,
      encryptedMetadata.length,
      metadataBox.mac.bytes,
    );
    return VaultEnvelope(
      encryptedFilename: base64UrlEncode(encryptedFilename),
      encryptedMetadata: base64UrlEncode(encryptedMetadata),
      wrappedDek: '',
    );
  }

  Future<String> decryptEncryptedString({
    required String encrypted,
    required SecretKey key,
  }) async {
    final bytes = base64Url.decode(paddedBase64(encrypted));
    if (bytes.length < 28) {
      throw ArgumentError('Missing encryption metadata');
    }
    final nonce = bytes.sublist(0, 12);
    final ciphertext = bytes.sublist(12, bytes.length - 16);
    final mac = bytes.sublist(bytes.length - 16);
    final clear = await _aes.decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
    );
    return utf8.decode(clear);
  }

  Future<Uint8List?> _readRange(File file, int start, int length) async {
    final values = await file
        .openRead(start, start + length)
        .expand((chunk) => chunk)
        .toList();
    if (values.isEmpty) return null;
    return Uint8List.fromList(values);
  }

  Uint8List _uint32(int value) {
    final data = Uint8List(4);
    final view = ByteData.sublistView(data);
    view.setUint32(0, value, Endian.little);
    return data;
  }

  int _readUint32(Uint8List data, int offset) =>
      ByteData.sublistView(data, offset, offset + 4)
          .getUint32(0, Endian.little);

  int _readUint64(Uint8List data, int offset) =>
      ByteData.sublistView(data, offset, offset + 8)
          .getUint64(0, Endian.little);

  Uint8List _chunkAad(
    int chunkIndex,
    int chunkCount,
    int plaintextSize,
  ) {
    final aad = Uint8List(32);
    aad.setRange(0, 8, formatMagic.codeUnits);
    final view = ByteData.sublistView(aad);
    view.setUint32(8, formatVersion, Endian.little);
    view.setUint32(12, chunkSize, Endian.little);
    view.setUint32(16, chunkIndex, Endian.little);
    view.setUint32(20, chunkCount, Endian.little);
    view.setUint64(24, plaintextSize, Endian.little);
    return aad;
  }

  String paddedBase64(String value) {
    final pad = (4 - value.length % 4) % 4;
    return '$value${'=' * pad}';
  }

  String base64UrlEncode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}
