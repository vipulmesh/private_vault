import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cryptography/cryptography.dart';

import '../../../core/network/api_client.dart';
import '../../../core/crypto/crypto_service.dart';
import '../../../core/crypto/vault_key_service.dart';

class VaultFile {
  VaultFile({
    required this.id,
    required this.name,
    required this.contentType,
    required this.size,
    required this.createdAt,
    this.encryptedFilename,
    this.encryptedMetadata,
    this.wrappedDek,
    this.encryptionVersion,
    this.legacyPlaintext = false,
  });

  factory VaultFile.fromJson(Map<String, dynamic> json) => VaultFile(
        id: json['id'] as String,
        name: json['originalFilename'] as String,
        contentType: json['contentType'] as String? ?? 'application/octet-stream',
        size: (json['fileSize'] as num).toInt(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        encryptedFilename: json['encryptedFilename'] as String?,
        encryptedMetadata: json['encryptedMetadata'] as String?,
        wrappedDek: json['wrappedDek'] as String?,
        encryptionVersion: json['encryptionVersion'] as String?,
        legacyPlaintext: json['legacyPlaintext'] as bool? ?? false,
      );

  final String id;
  final String name;
  final String contentType;
  final int size;
  final DateTime createdAt;
  final String? encryptedFilename;
  final String? encryptedMetadata;
  final String? wrappedDek;
  final String? encryptionVersion;
  final bool legacyPlaintext;
}

class FileRepository {
  FileRepository(this.api, {CryptoService? crypto, VaultKeyService? vaultKeys})
      : crypto = crypto ?? CryptoService(),
        vaultKeys = vaultKeys ?? VaultKeyService();

  final ApiClient api;
  final CryptoService crypto;
  final VaultKeyService vaultKeys;

  Future<List<VaultFile>> list() async {
    try {
      final response = await api.dio.get('/api/v1/files');
      return (response.data as List)
          .map((item) => VaultFile.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }

  Future<VaultFile> upload({
    required PlatformFile platformFile,
    required void Function(int sent, int total) onProgress,
  }) async {
    if (platformFile.size > 100 * 1024 * 1024) {
      throw Exception('File exceeds the 100 MB upload limit');
    }

    if (platformFile.path == null && platformFile.bytes == null) {
      throw Exception('The selected file could not be read');
    }

    final vaultKey = await vaultKeys.getOrCreateVaultKey();
    final dek = await crypto.generateKey();
    final envelope = await crypto.encryptMetadata(
      originalFilename: platformFile.name,
      dek: dek,
    );
    final wrappedDek = await crypto.wrapKey(
      key: dek,
      wrappingKey: vaultKey,
    );

    File? source;
    File? ciphertext;
    try {
      if (platformFile.path != null) {
        source = File(platformFile.path!);
      } else {
        source = File('${Directory.systemTemp.path}/privatevault-${platformFile.name}');
        await source.writeAsBytes(platformFile.bytes!, flush: true);
      }
      ciphertext = await crypto.encryptFile(source: source, dek: dek);
      final multipart = await MultipartFile.fromFile(
        ciphertext.path,
        filename: '${platformFile.name}.pvlt',
        contentType: DioMediaType('application', 'octet-stream'),
      );
      final form = FormData();
      form.files.add(MapEntry('file', multipart));
      form.fields
        ..add(MapEntry('encryptedFilename', envelope.encryptedFilename))
        ..add(MapEntry('encryptedMetadata', envelope.encryptedMetadata))
        ..add(MapEntry('wrappedDek', wrappedDek))
        ..add(MapEntry('encryptionVersion', 'PVLT-AES-GCM-V2'));

      final response = await api.dio.post(
        '/api/v1/files/upload',
        data: form,
        onSendProgress: onProgress,
      );
      return VaultFile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    } finally {
      if (ciphertext != null) await ciphertext.delete();
      if (platformFile.path == null && source != null) await source.delete();
    }
  }

  Future<VaultFile> uploadFile({
    required File source,
    required String filename,
    required void Function(int sent, int total) onProgress,
  }) async {
    if (await source.length() > 100 * 1024 * 1024) {
      throw Exception('File exceeds the 100 MB upload limit');
    }
    final vaultKey = await vaultKeys.getOrCreateVaultKey();
    final dek = await crypto.generateKey();
    final envelope = await crypto.encryptMetadata(
      originalFilename: filename,
      dek: dek,
    );
    final wrappedDek = await crypto.wrapKey(
      key: dek,
      wrappingKey: vaultKey,
    );
    final ciphertext = await crypto.encryptFile(source: source, dek: dek);
    try {
      final multipart = await MultipartFile.fromFile(
        ciphertext.path,
        filename: '$filename.pvlt',
        contentType: DioMediaType('application', 'octet-stream'),
      );
      final form = FormData();
      form.files.add(MapEntry('file', multipart));
      form.fields
        ..add(MapEntry('encryptedFilename', envelope.encryptedFilename))
        ..add(MapEntry('encryptedMetadata', envelope.encryptedMetadata))
        ..add(MapEntry('wrappedDek', wrappedDek))
        ..add(MapEntry('encryptionVersion', 'PVLT-AES-GCM-V2'));
      final response = await api.dio.post(
        '/api/v1/files/upload',
        data: form,
        onSendProgress: onProgress,
      );
      return VaultFile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    } finally {
      await ciphertext.delete();
    }
  }

  Future<String> download({
    required VaultFile file,
    required void Function(int received, int total) onProgress,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final encryptedPath =
        '${directory.path}${Platform.pathSeparator}${file.id}.pvlt';
    final downloadedFile = File(encryptedPath);
    try {
      await api.dio.download(
        '/api/v1/files/${file.id}/download',
        encryptedPath,
        onReceiveProgress: onProgress,
        options: Options(receiveTimeout: const Duration(minutes: 10)),
      );
      if (file.legacyPlaintext) {
        final legacyPath =
            '${directory.path}${Platform.pathSeparator}${file.name}';
        await downloadedFile.copy(legacyPath);
        return legacyPath;
      }
      final vaultKey = await vaultKeys.getOrCreateVaultKey();
      final wrappedDek = file.wrappedDek;
      final encryptedFilename = file.encryptedFilename;
      if (wrappedDek == null || encryptedFilename == null) {
        throw Exception('Missing encryption metadata');
      }
      final dek = await crypto.unwrapKey(
        wrappedKey: wrappedDek,
        wrappingKey: vaultKey,
      );
      final name = await crypto.decryptEncryptedString(
        encrypted: encryptedFilename,
        key: dek,
      );
      final safeName = name
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .trim();
      final localPath =
          '${directory.path}${Platform.pathSeparator}${safeName.isEmpty ? 'downloaded-file' : safeName}';
      await crypto.decryptFile(
        encrypted: downloadedFile,
        dek: dek,
        outputPath: localPath,
      );
      await downloadedFile.delete();
      return localPath;
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }

  Future<void> delete(String id) async {
    try {
      await api.dio.delete('/api/v1/files/$id');
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }

  Future<Map<String, dynamic>> createShare({
    required VaultFile file,
    required String password,
    DateTime? expiresAt,
    int? maxDownloads,
  }) async {
    if (file.legacyPlaintext ||
        file.wrappedDek == null ||
        file.encryptedFilename == null) {
      throw Exception(
        'Legacy plaintext files cannot be shared securely',
      );
    }
    final vaultKey = await vaultKeys.getOrCreateVaultKey();
    final dek = await crypto.unwrapKey(
      wrappedKey: file.wrappedDek!,
      wrappingKey: vaultKey,
    );
    final salt = crypto.randomBytes(16);
    final sharingKeyBytes = await crypto.deriveArgon2Id(
      password: password,
      salt: salt,
    );
    final sharingKey = SecretKey(sharingKeyBytes);
    final wrappedDek = await crypto.wrapKey(
      key: dek,
      wrappingKey: sharingKey,
    );
    try {
      final response = await api.dio.post(
        '/api/v1/files/${file.id}/shares',
        data: {
          'salt': crypto.base64UrlEncode(salt),
          'wrappedDek': wrappedDek,
          'encryptedFilename': file.encryptedFilename,
          'encryptionVersion': 'PVLT-AES-GCM-V2',
          'expiresAt': expiresAt?.toUtc().toIso8601String(),
          'maxDownloads': maxDownloads,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }
}
