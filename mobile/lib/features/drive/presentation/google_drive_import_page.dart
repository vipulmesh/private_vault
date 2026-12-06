import 'dart:io';

import 'package:flutter/material.dart';

import '../../files/data/file_repository.dart';
import '../data/google_drive_service.dart';

class GoogleDriveImportPage extends StatefulWidget {
  const GoogleDriveImportPage({
    super.key,
    required this.fileRepository,
  });

  final FileRepository fileRepository;

  @override
  State<GoogleDriveImportPage> createState() => _GoogleDriveImportPageState();
}

class _GoogleDriveImportPageState extends State<GoogleDriveImportPage> {
  final GoogleDriveService _drive = GoogleDriveService();
  final List<DriveItem> _items = [];
  final List<DriveItem> _selected = [];
  final List<String> _folderPath = [];
  String _folderId = 'root';
  bool _loading = false;
  String? _error;

  Future<void> _connect() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _drive.connect();
      await _browse();
    } catch (error) {
      if (!mounted) return;
      setState(() =>
          _error = error.toString().replaceFirst('GoogleSignInException: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _browse({String folderId = 'root'}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _drive.list(folderId: folderId);
      if (!mounted) return;
      setState(() {
        _folderId = folderId;
        _items
          ..clear()
          ..addAll(items);
        _selected.clear();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _importSelected() async {
    if (_selected.isEmpty) return;
    var completed = 0;
    for (final item in List<DriveItem>.from(_selected)) {
      if (!mounted) return;
      setState(() => _loading = true);
      File? plaintext;
      try {
        plaintext = await _drive.download(item);
        await widget.fileRepository.uploadFile(
          source: plaintext,
          filename: item.name,
          onProgress: (_, __) {},
        );
        completed++;
      } catch (_) {
        if (!mounted) return;
        setState(() => _error = 'Failed to import ${item.name}');
      } finally {
        if (plaintext != null) {
          try {
            await plaintext.delete();
          } catch (_) {}
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _selected.clear();
    });
    if (completed > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $completed file(s)')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Google Drive',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (_drive.isConnected)
                  TextButton(
                    onPressed: () async {
                      await _drive.disconnect();
                      setState(() {
                        _items.clear();
                        _selected.clear();
                      });
                    },
                    child: const Text('Disconnect'),
                  ),
              ],
            ),
          ),
          if (!_drive.isConnected)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_to_drive, size: 52),
                      const SizedBox(height: 12),
                      const Text(
                        'PrivateVault will request read-only access to browse and import selected Google Drive files. Nothing is uploaded until you choose a file.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _loading ? null : _connect,
                        child: const Text('Connect Google Drive'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: Column(
                children: [
                  if (_folderPath.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () {
                              final folderId =
                                  _folderPath.isEmpty ? 'root' : _folderPath.removeLast();
                              _browse(folderId: folderId);
                        },
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back'),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(_error!, style: const TextStyle(color: Colors.red)),
                    ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.separated(
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, index) {
                              final item = _items[index];
                              final selected = _selected.contains(item);
                              return ListTile(
                                leading: item.isFolder
                                    ? const Icon(Icons.folder_outlined)
                                    : Checkbox(
                                        value: selected,
                                        onChanged: (value) => setState(() {
                                          if (value == true) {
                                            _selected.add(item);
                                          } else {
                                            _selected.remove(item);
                                          }
                                        }),
                                      ),
                                title: Text(item.name),
                                subtitle: Text(
                                  item.isFolder
                                      ? 'Folder'
                                      : '${item.size} bytes',
                                ),
                                trailing: item.isFolder
                                    ? IconButton(
                                        tooltip: 'Open folder',
                                        icon: const Icon(Icons.chevron_right),
                                        onPressed: () {
                                          _folderPath.add(_folderId);
                                          _browse(folderId: item.id);
                                        },
                                      )
                                    : null,
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton(
                      onPressed:
                          _loading || _selected.isEmpty ? null : _importSelected,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(
                        'Import ${_selected.length} selected file(s)',
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
