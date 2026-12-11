import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../core/miniapp_installer/miniapp_installer_service.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../shared/widgets/nexora_ui_components.dart';

enum _ImportMode { downloadsScan, packageFile, devFolder }

/// Shared manual `.nexora` & debug dev-folder importer with pre-install
/// Zip-Slip/manifest/SHA-256 validation, permission summary, and explicit
/// "unsigned/unverified source" confirmation.
class MiniAppImportHelper {
  const MiniAppImportHelper._();

  static Future<void> showImportSheetAndInstall(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final mode = await showNexoraSheet<_ImportMode>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Import Mini-App',
        subtitle: 'Install a local .nexora archive or unpacked folder',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.download_for_offline_outlined),
                title: const Text('Browse Downloads (.nexora)'),
                subtitle: const Text(
                  'Pick .nexora packages directly in-app (bypasses Android picker filters)',
                ),
                onTap: () => Navigator.pop(ctx, _ImportMode.downloadsScan),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: const Text('Import .nexora / .zip (System Picker)'),
                subtitle: const Text(
                  'Open the system file picker for .nexora or .zip archives',
                ),
                onTap: () => Navigator.pop(ctx, _ImportMode.packageFile),
              ),
              if (kDebugMode) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.folder_open_rounded),
                  title: const Text('Import folder (dev mode)'),
                  subtitle: const Text(
                    'Debug only: pick an unpacked folder containing manifest.json',
                  ),
                  onTap: () => Navigator.pop(ctx, _ImportMode.devFolder),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (mode == null || !context.mounted) return;

    final installer = ref.read(miniAppInstallerProvider);
    try {
      late final Uint8List bytes;
      late final String sourceLabel;

      if (mode == _ImportMode.downloadsScan) {
        final chosenFile = await _pickFromDeviceDownloads(context, ref);
        if (chosenFile == null) return;
        bytes = await chosenFile.readAsBytes();
        sourceLabel = 'local:${p.basename(chosenFile.path)}';
      } else if (mode == _ImportMode.packageFile) {
        final picked = await FilePicker.pickFile(
          dialogTitle: 'Select .nexora package',
          type: FileType.any,
        );
        if (picked == null) return;
        bytes = await picked.readAsBytes();
        sourceLabel = 'local:${picked.name}';
      } else {
        final dirUri = await FilePicker.pickDirectory(
          dialogTitle: 'Select unpacked mini-app folder',
        );
        if (dirUri == null) return;
        final resolvedPath = dirUri.scheme == 'file'
            ? dirUri.toFilePath()
            : Uri.decodeFull(dirUri.path);
        final dir = Directory(resolvedPath);
        if (!await dir.exists()) {
          throw MiniAppInstallException(
            'Picked folder URI ($dirUri) is not directly readable as a filesystem path; pick from local storage or use a .nexora archive.',
          );
        }
        bytes = await installer.packDirectoryBytes(dir);
        sourceLabel = 'dev-folder:$resolvedPath';
      }

      final inspection = await installer.inspectPackageBytes(bytes);
      if (!context.mounted) return;

      final confirmed = await showReviewAndConfirmDialog(
        context: context,
        inspection: inspection,
        sourceLabel: sourceLabel,
      );
      if (confirmed != true || !context.mounted) return;

      final installed = await installer.installFromBytes(
        packageBytes: bytes,
        expectedSha256: inspection.sha256Hex,
        sourceUrl: sourceLabel,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${installed.name} v${installed.version} (${installed.type})',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import rejected: $e')),
        );
      }
    }
  }

  static Future<File?> _pickFromDeviceDownloads(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final storage = ref.read(storagePermissionServiceProvider);
    final stats = await storage.getDeviceStorageStats();
    final roots = <String>[
      if (stats?.downloadsDir.isNotEmpty ?? false) stats!.downloadsDir,
      if (stats?.documentsDir.isNotEmpty ?? false) stats!.documentsDir,
      if (stats?.internalRoot.isNotEmpty ?? false) stats!.internalRoot,
      '/storage/emulated/0/Download',
    ];

    final found = <File>[];
    final seen = <String>{};
    for (final root in roots) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      try {
        for (final ent in dir.listSync(followLinks: false)) {
          if (ent is File) {
            final lower = ent.path.toLowerCase();
            if ((lower.endsWith('.nexora') || lower.endsWith('.zip')) &&
                seen.add(ent.path)) {
              found.add(ent);
            }
          }
        }
      } catch (_) {}
    }

    if (!context.mounted) return null;
    if (found.isEmpty) {
      final status = await storage.getAccessStatus();
      if (!context.mounted) return null;
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No .nexora Found in Downloads'),
          content: Text(
            status.hasBroadOrSafAccess
                ? 'No .nexora or .zip files were found in Downloads/Documents. Use the System Picker to select a file from another folder.'
                : 'Android scoped storage hides non-media files like .nexora from direct folder scans until All-Files Access is granted, or you can pick it directly using the System Picker.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: const Text('Cancel'),
            ),
            if (!status.hasBroadOrSafAccess)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'grant'),
                child: const Text('Allow Access'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'picker'),
              child: const Text('System Picker'),
            ),
          ],
        ),
      );
      if (action == 'grant') {
        await storage.requestAllFilesAccess();
      } else if (action == 'picker') {
        final picked = await FilePicker.pickFile(
          dialogTitle: 'Select .nexora package',
          type: FileType.any,
        );
        if (picked != null && picked.path != null) {
          return File(picked.path!);
        }
        if (picked != null && context.mounted) {
          final bytes = await picked.readAsBytes();
          final installer = ref.read(miniAppInstallerProvider);
          final inspection = await installer.inspectPackageBytes(bytes);
          if (!context.mounted) return null;
          final ok = await showReviewAndConfirmDialog(
            context: context,
            inspection: inspection,
            sourceLabel: 'local:${picked.name}',
          );
          if (ok == true) {
            final installed = await installer.installFromBytes(
              packageBytes: bytes,
              expectedSha256: inspection.sha256Hex,
              sourceUrl: 'local:${picked.name}',
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Imported ${installed.name} v${installed.version} (${installed.type})',
                  ),
                ),
              );
            }
          }
        }
      }
      return null;
    }

    return showNexoraSheet<File>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: 'Select Package',
        subtitle: '${found.length} package(s) found',
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: found.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final f = found[i];
            final sizeKb = (f.lengthSync() / 1024).toStringAsFixed(1);
            return ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(p.basename(f.path)),
              subtitle: Text('$sizeKb KB • ${p.dirname(f.path)}'),
              onTap: () => Navigator.pop(ctx, f),
            );
          },
        ),
      ),
    );
  }

  /// Displays pre-install permission summary + unsigned/unverified warning.
  static Future<bool?> showReviewAndConfirmDialog({
    required BuildContext context,
    required MiniAppPackageInspection inspection,
    required String sourceLabel,
  }) {
    final theme = Theme.of(context);
    final m = inspection.manifest;
    final warningColor = NexoraColors.warning(theme.brightness);

    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Install ${m.name}?'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!inspection.isSignedAndTrusted)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: warningColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: warningColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: warningColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Unsigned / unverified source: verify you trust this local package before installing.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text('ID: ${m.id}', style: theme.textTheme.bodySmall),
                Text(
                  'Version ${m.version} • ${m.type.serializedName} • ${m.license}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'Source: $sourceLabel',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'SHA-256: ${inspection.sha256Hex.substring(0, 16)}…',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Requested Permissions (${m.permissions.length})',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                if (m.permissions.isEmpty)
                  Text(
                    'No native device permissions declared.',
                    style: theme.textTheme.bodySmall,
                  )
                else
                  for (final perm in m.permissions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.shield_outlined, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${MiniAppPermissionCatalog.labelFor(perm)} — ${MiniAppPermissionCatalog.descriptionFor(perm)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                if (m.isWebApp && !m.exposeBridge) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Remote isolation: NexoraBridge JS APIs are disabled for this webapp.',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Install'),
          ),
        ],
      ),
    );
  }
}
