import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/network/api_client.dart';

class VaultFile {
  VaultFile({
    required this.id,
    required this.name,
    required this.contentType,
    required this.size,
    required this.createdAt,
  });

  factory VaultFile.fromJson(Map<String, dynamic> json) => VaultFile(
        id: json['id'] as String,
        name: json['originalFilename'] as String,
        contentType: json['contentType'] as String? ?? 'application/octet-stream',
        size: (json['fileSize'] as num).toInt(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );

  final String id;
  final String name;
  final String contentType;
  final int size;
  final DateTime createdAt;
}

class FileRepository {
  FileRepository(this.api);

  final ApiClient api;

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
    MultipartFile multipart;
    if (platformFile.path != null) {
      multipart = await MultipartFile.fromFile(
        platformFile.path!,
        filename: platformFile.name,
      );
    } else if (platformFile.bytes != null) {
      multipart = MultipartFile.fromBytes(
        platformFile.bytes!,
        filename: platformFile.name,
      );
    } else {
      throw Exception('The selected file could not be read');
    }

    try {
      final response = await api.dio.post(
        '/api/v1/files/upload',
        data: FormData.fromMap({'file': multipart}),
        onSendProgress: onProgress,
      );
      return VaultFile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(api.errorMessage(error));
    }
  }

  Future<String> download({
    required VaultFile file,
    required void Function(int received, int total) onProgress,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final localPath =
        '${directory.path}${Platform.pathSeparator}${file.name}';
    try {
      await api.dio.download(
        '/api/v1/files/${file.id}/download',
        localPath,
        onReceiveProgress: onProgress,
        options: Options(receiveTimeout: const Duration(minutes: 10)),
      );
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
}
