import 'dart:convert';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class DriveItem {
  DriveItem({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.modifiedTime,
    required this.size,
  });

  factory DriveItem.fromJson(Map<String, dynamic> json) => DriveItem(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'Untitled',
        mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
        modifiedTime:
            DateTime.tryParse(json['modifiedTime'] as String? ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
        size: int.tryParse(json['size'] as String? ?? '0') ?? 0,
      );

  final String id;
  final String name;
  final String mimeType;
  final DateTime modifiedTime;
  final int size;

  bool get isFolder => mimeType == 'application/vnd.google-apps.folder';
}

class GoogleDriveService {
  GoogleDriveService() {
    final clientId = const String.fromEnvironment('GOOGLE_CLIENT_ID');
    GoogleSignIn.instance.initialize(
      clientId: clientId.isEmpty ? null : clientId,
    );
  }

  static const scopes = <String>[
    'https://www.googleapis.com/auth/drive.readonly',
  ];

  GoogleSignInAccount? _account;

  bool get isConnected => _account != null;

  Future<void> connect() async {
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw StateError('Google authentication is not supported on this platform');
    }
    _account = await GoogleSignIn.instance.authenticate(
      scopeHint: scopes,
    );
  }

  Future<void> disconnect() async {
    await GoogleSignIn.instance.disconnect();
    _account = null;
  }

  Future<Map<String, String>> _authorizationHeaders() async {
    final account = _account;
    if (account == null) {
      throw StateError('Google Drive is not connected');
    }
    final authorization =
        await account.authorizationClient.authorizationForScopes(scopes);
    if (authorization == null) {
      throw StateError('Google Drive permission is no longer available');
    }
    return <String, String>{
      'Authorization': 'Bearer ${authorization.accessToken}',
    };
  }

  Future<List<DriveItem>> list({
    String folderId = 'root',
    String pageToken = '',
  }) async {
    final headers = await _authorizationHeaders();
    final query = <String, String>{
      'q': "'$folderId' in parents and trashed=false",
      'fields': 'nextPageToken,files(id,name,mimeType,size,modifiedTime)',
      'pageSize': '100',
      'orderBy': 'folder desc,name',
      if (pageToken.isNotEmpty) 'pageToken': pageToken,
    };
    final uri = Uri.https(
      'www.googleapis.com',
      '/drive/v3/files',
      query,
    );
    final response = await http.get(uri, headers: headers);
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError('Google Drive authorization expired or revoked');
    }
    if (response.statusCode != 200) {
      throw StateError('Unable to list Google Drive files');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final files = (json['files'] as List<dynamic>? ?? [])
        .map((item) => DriveItem.fromJson(item as Map<String, dynamic>))
        .toList();
    return files;
  }

  Future<File> download(DriveItem item) async {
    if (item.isFolder) {
      throw ArgumentError('Folders cannot be downloaded as files');
    }
    final headers = await _authorizationHeaders();
    final uri = Uri.https(
      'www.googleapis.com',
      '/drive/v3/files/${Uri.encodeComponent(item.id)}',
      {'alt': 'media'},
    );
    final request = http.Request('GET', uri)..headers.addAll(headers);
    final response = await http.Client().send(request);
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError('Google Drive authorization expired or revoked');
    }
    if (response.statusCode != 200) {
      throw StateError('Unable to download Google Drive file');
    }
    final directory = await getTemporaryDirectory();
    final safeName = item.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File('${directory.path}${Platform.pathSeparator}$safeName');
    final sink = file.openWrite();
    try {
      await response.stream.pipe(sink);
    } catch (_) {
      await sink.close();
      await file.delete();
      rethrow;
    }
    return file;
  }
}
