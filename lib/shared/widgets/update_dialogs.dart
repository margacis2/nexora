import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers/core_providers.dart';
import '../../core/updates/github_update_service.dart';

/// Shows an Update / Skip dialog when a newer NEXORA GitHub release exists.
Future<void> showNexoraAppUpdateDialog(
  BuildContext context,
  WidgetRef ref,
  NexoraAppUpdateInfo update,
) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('NEXORA v${update.latestVersion} Available'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current version: v${update.currentVersion}\nLatest on GitHub: v${update.latestVersion}',
            ),
            if (update.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                update.releaseNotes,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            await ref
                .read(githubUpdateServiceProvider)
                .skipNexoraVersion(update.latestVersion);
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Skip'),
        ),
        FilledButton.icon(
          onPressed: () async {
            final target = update.apkDownloadUrl ?? update.releaseUrl;
            Navigator.pop(ctx);
            await launchUrl(
              Uri.parse(target),
              mode: LaunchMode.externalApplication,
            );
          },
          icon: const Icon(Icons.system_update_rounded),
          label: const Text('Update'),
        ),
      ],
    ),
  );
}

/// Shows an Update / Skip dialog when installed mini-apps have newer versions
/// in the live GitHub `nexora-miniapps` registry.
Future<void> showMiniAppUpdatesDialog(
  BuildContext context,
  WidgetRef ref,
  List<MiniAppUpdateCandidate> updates,
) async {
  if (updates.isEmpty) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      var updating = false;
      return StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(
            updates.length == 1
                ? '${updates.first.installed.name} Update Available'
                : '${updates.length} Mini-App Updates Available',
          ),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final u in updates)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(u.installed.name),
                    subtitle: Text(
                      'v${u.installed.version} → v${u.remote.version}',
                    ),
                  ),
                if (updating) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: updating
                  ? null
                  : () async {
                      final svc = ref.read(githubUpdateServiceProvider);
                      for (final u in updates) {
                        await svc.skipMiniAppVersion(
                          u.installed.id,
                          u.remote.version,
                        );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
              child: const Text('Skip'),
            ),
            FilledButton.icon(
              onPressed: updating
                  ? null
                  : () async {
                      setDlg(() => updating = true);
                      final reg = ref.read(miniAppRegistryProvider);
                      final installer = ref.read(miniAppInstallerProvider);
                      var okCount = 0;
                      for (final u in updates) {
                        try {
                          final bytes = await reg.fetchPackageBytes(u.remote);
                          await installer.installFromBytes(
                            packageBytes: bytes,
                            expectedSha256: u.remote.sha256,
                            sourceUrl: u.remote.packageUrl,
                          );
                          okCount++;
                        } catch (_) {}
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Updated $okCount of ${updates.length} mini-app(s).',
                            ),
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.download_rounded),
              label: const Text('Update'),
            ),
          ],
        ),
      );
    },
  );
}
