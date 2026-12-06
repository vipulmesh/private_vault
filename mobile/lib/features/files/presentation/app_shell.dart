import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/data/auth_repository.dart';
import '../data/file_repository.dart';
import 'dashboard_page.dart';
import 'file_manager_page.dart';
import 'profile_page.dart';
import '../../drive/presentation/google_drive_import_page.dart';
import '../../activity/presentation/activity_page.dart';
import '../../activity/data/activity_repository.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.authRepository,
    required this.fileRepository,
    required this.onLoggedOut,
  });

  final AuthRepository authRepository;
  final FileRepository fileRepository;
  final VoidCallback onLoggedOut;

  @override
  State<AppShell> createState() => _AppShellState();
  }

  @override

class _AppShellState extends State<AppShell> {
  int _index = 0;
  List<VaultFile> _files = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    _showFirstLaunchDrivePrompt();
  }

  Future<void> _showFirstLaunchDrivePrompt() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool('google_drive_prompted') == true) return;
    await preferences.setBool('google_drive_prompted', true);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import from Google Drive'),
        content: const Text(
          'Optional: connect Google Drive to browse and import selected files. '
          'PrivateVault will request read-only access. Files are encrypted on '
          'this device before upload.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip for now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _index = 2);
            },
            child: const Text('Connect Google Drive'),
          ),
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final files = await widget.fileRepository.list();
      if (!mounted) return;
      setState(() => _files = files);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error =
          error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;

    final file = result.files.single;
    double progress = 0;
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Uploading'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(file.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 16),
                LinearProgressIndicator(value: progress),
              ],
            ),
          );
        },
      ),
    );

    try {
      final uploaded = await widget.fileRepository.upload(
        platformFile: file,
        onProgress: (sent, total) {
          progress = total == 0 ? 0 : sent / total;
          if (Navigator.of(context).canPop()) {
            setState(() {});
          }
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      setState(() => _files = [uploaded, ..._files]);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload complete')),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _download(VaultFile file) async {
    double progress = 0;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Downloading'),
            content: LinearProgressIndicator(value: progress),
          );
        },
      ),
    );
    try {
      final path = await widget.fileRepository.download(
        file: file,
        onProgress: (received, total) {
          progress = total == 0 ? 0 : received / total;
        },
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      final result = await OpenFilex.open(path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _delete(VaultFile file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete file?'),
        content: Text('${file.name} will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.fileRepository.delete(file.id);
      if (!mounted) return;
      setState(() => _files.removeWhere((item) => item.id == file.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _share(VaultFile file) async {
      final passwordController = TextEditingController();
      final confirmed = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Create secure share'),
          content: TextField(
            controller: passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Separate sharing password',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, passwordController.text),
              child: const Text('Create'),
            ),
          ],
        ),
      );
      passwordController.dispose();
      if (confirmed == null || confirmed.isEmpty) return;
      try {
        final share = await widget.fileRepository.createShare(
          file: file,
          password: confirmed,
        );
        if (!mounted) return;
        final token = share['shareToken'] as String;
        final baseUrl = const String.fromEnvironment(
          'RECIPIENT_WEB_URL',
          defaultValue: 'http://localhost',
        );
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Secure share created'),
            content: SelectableText('$baseUrl/?token=$token'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ],
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        files: _files,
        loading: _loading,
        error: _error,
        onRefresh: _refresh,
        onUpload: _pickAndUpload,
        onOpenFiles: () => setState(() => _index = 1),
      ),
      FileManagerPage(
        files: _files,
        loading: _loading,
        error: _error,
        onRefresh: _refresh,
        onUpload: _pickAndUpload,
        onDownload: _download,
        onDelete: _delete,
        onShare: _share,
      ),
      GoogleDriveImportPage(fileRepository: widget.fileRepository),
      ActivityPage(
        repository: ActivityRepository(widget.fileRepository.api),
      ),
      ProfilePage(
        authRepository: widget.authRepository,
        onLoggedOut: widget.onLoggedOut,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Files',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud),
            label: 'Drive',
          ),
          NavigationDestination(
            icon: Icon(Icons.timeline_outlined),
            selectedIcon: Icon(Icons.timeline),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
