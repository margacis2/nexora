import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Scoped-storage-friendly File Manager inspecting NEXORA's local documents,
/// exports, downloads, backups, and mini-app storage usage.
class FileManagerScreen extends ConsumerStatefulWidget {
  const FileManagerScreen({super.key});

  @override
  ConsumerState<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends ConsumerState<FileManagerScreen> {
  Directory? _docsRoot;
  Directory? _currentDir;
  List<FileSystemEntity> _entries = const [];
  int _miniAppStorageBytes = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initDirs();
  }

  Future<void> _initDirs() async {
    final docs = await getApplicationDocumentsDirectory();
    final miniBytes =
        await ref.read(miniAppInstallerProvider).computeTotalStorageBytes();
    _docsRoot = docs;
    _currentDir = docs;
    _miniAppStorageBytes = miniBytes;
    await _reload();
  }

  Future<void> _reload() async {
    final dir = _currentDir;
    if (dir == null) return;
    setState(() => _loading = true);
    final items = dir.existsSync() ? dir.listSync() : <FileSystemEntity>[];
    items.sort((a, b) {
      if (a is Directory && b is File) return -1;
      if (a is File && b is Directory) return 1;
      return p.basename(a.path).compareTo(p.basename(b.path));
    });
    if (mounted) {
      setState(() {
        _entries = items;
        _loading = false;
      });
    }
  }

  Future<void> _importIntoSandbox() async {
    final picked = await FilePicker.pickFile(dialogTitle: 'Import file to NEXORA');
    if (picked == null || _currentDir == null) return;
    final bytes = await picked.readAsBytes();
    final dest = File(p.join(_currentDir!.path, picked.name));
    await dest.writeAsBytes(bytes, flush: true);
    await _reload();
  }

  Future<void> _renameFile(File file) async {
    final ctrl = TextEditingController(text: p.basename(file.path));
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename File'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Filename'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (newName == null ||
        newName.isEmpty ||
        newName.contains('/') ||
        newName.contains('\\')) {
      return;
    }
    await file.rename(p.join(file.parent.path, newName));
    await _reload();
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final atRoot = _currentDir == null ||
        _docsRoot == null ||
        _currentDir!.path == _docsRoot!.path;

    return Scaffold(
      appBar: AppBar(
        title: Text(atRoot ? 'File Manager' : p.basename(_currentDir!.path)),
        leading: !atRoot
            ? IconButton(
                tooltip: 'Up directory',
                icon: const Icon(Icons.arrow_upward_rounded),
                onPressed: () {
                  _currentDir = _currentDir!.parent;
                  _reload();
                },
              )
            : null,
        actions: [
          IconButton(
            tooltip: 'Import file',
            onPressed: _importIntoSandbox,
            icon: const Icon(Icons.add_box_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsivePageContainer(
          child: Column(
            children: [
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.pie_chart_outline_rounded),
                  title: const Text('Storage Breakdown'),
                  subtitle: Text(
                    'Installed Mini-Apps: ${_formatBytes(_miniAppStorageBytes)} • '
                    'Scoped Storage Sandbox: ${_entries.length} items here',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _entries.isEmpty
                        ? Center(
                            child: NexoraEmptyState(
                              icon: Icons.folder_open_outlined,
                              title: 'Directory empty',
                              message:
                                  'Exports (PDFs, images, backups, CSVs) and imported files appear here.',
                              actionLabel: 'Import File',
                              onAction: _importIntoSandbox,
                            ),
                          )
                        : ListView.separated(
                            itemCount: _entries.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 6),
                            itemBuilder: (context, idx) {
                              final entity = _entries[idx];
                              final name = p.basename(entity.path);
                              if (entity is Directory) {
                                return Card(
                                  child: ListTile(
                                    leading: const Icon(Icons.folder_outlined),
                                    title: Text(name),
                                    trailing:
                                        const Icon(Icons.chevron_right_rounded),
                                    onTap: () {
                                      _currentDir = entity;
                                      _reload();
                                    },
                                  ),
                                );
                              }
                              final file = entity as File;
                              final size = file.existsSync()
                                  ? file.lengthSync()
                                  : 0;
                              return Card(
                                child: ListTile(
                                  leading:
                                      const Icon(Icons.insert_drive_file_outlined),
                                  title: Text(name),
                                  subtitle: Text(_formatBytes(size)),
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (act) async {
                                      if (act == 'share') {
                                        await SharePlus.instance.share(
                                          ShareParams(files: [XFile(file.path)]),
                                        );
                                      } else if (act == 'rename') {
                                        await _renameFile(file);
                                      } else if (act == 'delete') {
                                        await file.delete();
                                        await _reload();
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                          value: 'share', child: Text('Share')),
                                      PopupMenuItem(
                                          value: 'rename',
                                          child: Text('Rename')),
                                      PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete')),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
