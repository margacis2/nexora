import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/design/design_system.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../core/permissions/permission_service.dart';
import '../../platform/android/nexora_webshell_bridge.dart';
import '../../platform/android/nexora_webview_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Trust classification displayed in install consent sheets & Store.
enum MiniAppTrustLevel {
  official('Official', Icons.verified_rounded),
  verified('Verified', Icons.verified_user_outlined),
  community('Community (unverified)', Icons.groups_outlined),
  local('Local (unverified)', Icons.folder_outlined);

  const MiniAppTrustLevel(this.label, this.icon);
  final String label;
  final IconData icon;

  Color badgeColor(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return switch (this) {
      MiniAppTrustLevel.official => NexoraColors.success(brightness),
      MiniAppTrustLevel.verified => Theme.of(context).colorScheme.primary,
      MiniAppTrustLevel.community => NexoraColors.warning(brightness),
      MiniAppTrustLevel.local => Theme.of(context).colorScheme.onSurfaceVariant,
    };
  }
}

Color riskColorFor(BuildContext context, String riskLevel) {
  final brightness = Theme.of(context).brightness;
  return switch (riskLevel) {
    'high' => NexoraColors.error(brightness),
    'medium' => NexoraColors.warning(brightness),
    _ => NexoraColors.success(brightness),
  };
}

/// Shows a plain-language, risk-graded permission consent sheet before installing
/// or launching a mini-app.
Future<bool> showPermissionConsentSheet({
  required BuildContext context,
  required MiniAppManifest manifest,
  required MiniAppTrustLevel trustLevel,
  String confirmLabel = 'Install',
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final trustColor = trustLevel.badgeColor(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        manifest.name,
                        style: theme.textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Chip(
                      avatar: Icon(trustLevel.icon, size: 16, color: trustColor),
                      label: Text(
                        trustLevel.label,
                        style: TextStyle(color: trustColor, fontSize: 12),
                      ),
                      side: BorderSide(color: trustColor.withValues(alpha: 0.4)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${manifest.id} • v${manifest.version} • ${manifest.resolvedKind.serializedName}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Requested Permissions (${manifest.permissions.length})',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (manifest.permissions.isEmpty)
                  const Text('No extra device permissions requested.')
                else
                  for (final perm in manifest.permissions)
                    Builder(
                      builder: (c) {
                        final risk = MiniAppPermissionCatalog.riskLevelFor(perm);
                        final rc = riskColorFor(c, risk);
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.shield_outlined, color: rc),
                          title: Text(MiniAppPermissionCatalog.labelFor(perm)),
                          subtitle: Text(
                            MiniAppPermissionCatalog.descriptionFor(perm),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: rc.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              risk.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: rc,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(confirmLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result == true;
}

/// Per-mini-app Permission Center (`Settings > Mini-apps > [app]`).
class MiniAppPermissionCenterScreen extends ConsumerStatefulWidget {
  const MiniAppPermissionCenterScreen({
    super.key,
    required this.app,
    required this.permissions,
  });

  final InstalledMiniApp app;
  final List<String> permissions;

  @override
  ConsumerState<MiniAppPermissionCenterScreen> createState() =>
      _MiniAppPermissionCenterScreenState();
}

class _MiniAppPermissionCenterScreenState
    extends ConsumerState<MiniAppPermissionCenterScreen> {
  Map<String, PermissionGrantState> _grants = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final svc = ref.read(permissionServiceProvider);
    final map = await svc.getGrantsForApp(widget.app.id);
    if (!mounted) return;
    setState(() {
      _grants = map;
      _loading = false;
    });
  }

  Future<void> _setState(String perm, PermissionGrantState next) async {
    await ref.read(permissionServiceProvider).setGrantState(
          appId: widget.app.id,
          permission: perm,
          state: next,
        );
    if (mounted) {
      setState(() => _grants[perm] = next);
    }
  }

  Future<void> _clearSession() async {
    final safeProfile =
        'nexora_app_${widget.app.id.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';
    await NexoraWebViewBridge.instance.clearProfile(safeProfile);
    await NexoraWebShellBridge.instance.clearWebShellSession(widget.app.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cleared session data for ${widget.app.name}')),
      );
    }
  }

  Future<void> _resetDefaults() async {
    await ref.read(permissionServiceProvider).resetGrantsForApp(widget.app.id);
    if (mounted) {
      setState(() => _grants = {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permissions reset to Ask.')),
      );
    }
  }

  Future<void> _uninstall() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Uninstall ${widget.app.name}?'),
        content: const Text(
          'This removes the mini-app, its isolated session data, and saved permissions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Uninstall'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _clearSession();
    await ref.read(miniAppInstallerProvider).uninstall(widget.app.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Scaffold(
      appBar: AppBar(title: Text(app.name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(NexoraShapes.spaceMd),
              children: [
                NexoraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app.name, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        '${app.id} • v${app.version} • Updated ${app.updatedAt.toLocal().toString().split(" ").first}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: NexoraShapes.spaceMd),
                const NexoraSectionHeader(
                  title: 'Permissions',
                  subtitle: 'Denying a permission degrades only that feature.',
                ),
                const SizedBox(height: NexoraShapes.spaceSm),
                NexoraCard(
                  padding: EdgeInsets.zero,
                  child: widget.permissions.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No permissions declared.'),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < widget.permissions.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              Builder(
                                builder: (c) {
                                  final perm = widget.permissions[i];
                                  final current =
                                      _grants[perm] ?? PermissionGrantState.ask;
                                  final risk =
                                      MiniAppPermissionCatalog.riskLevelFor(perm);
                                  final rc = riskColorFor(c, risk);
                                  return Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.shield_outlined,
                                                size: 18, color: rc),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                MiniAppPermissionCatalog
                                                    .labelFor(perm),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        SegmentedButton<PermissionGrantState>(
                                          segments: const [
                                            ButtonSegment(
                                              value: PermissionGrantState.ask,
                                              label: Text('Ask'),
                                            ),
                                            ButtonSegment(
                                              value: PermissionGrantState.allow,
                                              label: Text('Allow'),
                                            ),
                                            ButtonSegment(
                                              value: PermissionGrantState.deny,
                                              label: Text('Deny'),
                                            ),
                                          ],
                                          selected: {current},
                                          onSelectionChanged: (sel) =>
                                              _setState(perm, sel.first),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: NexoraShapes.spaceMd),
                NexoraCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.cleaning_services_outlined),
                        title: const Text('Clear Session Data'),
                        onTap: _clearSession,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.restore_rounded),
                        title: const Text('Reset Permissions to Defaults'),
                        onTap: _resetDefaults,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.delete_outline_rounded,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        title: Text(
                          'Uninstall',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        onTap: _uninstall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
