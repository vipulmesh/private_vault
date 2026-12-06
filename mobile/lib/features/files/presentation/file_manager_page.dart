import 'package:flutter/material.dart';

import '../data/file_repository.dart';
import 'dashboard_page.dart';

class FileManagerPage extends StatefulWidget {
  const FileManagerPage({
    super.key,
    required this.files,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onUpload,
    required this.onDownload,
    required this.onDelete,
    required this.onShare,
  });

  final List<VaultFile> files;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onUpload;
  final Future<void> Function(VaultFile file) onDownload;
  final Future<void> Function(VaultFile file) onDelete;
  final Future<void> Function(VaultFile file) onShare;

  @override
  State<FileManagerPage> createState() => _FileManagerPageState();
}

class _FileManagerPageState extends State<FileManagerPage> {
  String _query = '';
  String _sort = 'Date';

  List<VaultFile> get _visibleFiles {
    final visible = widget.files.where(
      (file) => file.name.toLowerCase().contains(_query.toLowerCase()),
    ).toList();
    switch (_sort) {
      case 'Name':
        visible.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'Size':
        visible.sort((a, b) => b.size.compareTo(a.size));
        break;
      default:
        visible.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return visible;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              children: [
                Text(
                  'Files',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: widget.loading ? null : () => widget.onRefresh(),
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Upload',
                  onPressed: widget.loading ? null : () => widget.onUpload(),
                  icon: const Icon(Icons.upload_outlined),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      isDense: true,
                      hintText: 'Search files',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _sort,
                    items: const ['Date', 'Name', 'Size']
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _sort = value);
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: widget.onRefresh,
              child: widget.loading
                  ? const Center(child: CircularProgressIndicator())
                  : widget.error != null
                      ? ListView(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  const Icon(Icons.cloud_off_outlined, size: 44),
                                  const SizedBox(height: 12),
                                  Text(widget.error!, textAlign: TextAlign.center),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: () => widget.onRefresh(),
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : _visibleFiles.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 140),
                                Icon(Icons.folder_open_outlined, size: 56),
                                SizedBox(height: 12),
                                Center(child: Text('No files yet')),
                              ],
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                              itemCount: _visibleFiles.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 4),
                              itemBuilder: (context, index) {
                                final file = _visibleFiles[index];
                                return Card(
                                  child: ListTile(
                                    leading: Icon(
                                      fileIcon(file.name),
                                      color: const Color(0xFF4F46E5),
                                    ),
                                    title: Text(
                                      file.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      '${formatSize(file.size)} • ${formatDate(file.createdAt)}',
                                    ),
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (action) {
                                        if (action == 'download') {
                                          widget.onDownload(file);
                                        } else if (action == 'delete') {
                                          widget.onDelete(file);
                                          } else if (action == 'share') {
                                            widget.onShare(file);
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'download',
                                          child: Row(
                                            children: [
                                              Icon(Icons.download_outlined),
                                              SizedBox(width: 8),
                                              Text('Download'),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            children: [
                                              Icon(Icons.delete_outline),
                                              SizedBox(width: 8),
                                              Text('Delete'),
                                            ],
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'share',
                                          child: Row(
                                            children: [
                                              Icon(Icons.link_outlined),
                                              SizedBox(width: 8),
                                              Text('Create share'),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
