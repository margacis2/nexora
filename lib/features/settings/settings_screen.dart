import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers/core_providers.dart';
import '../../app/providers/personalization_provider.dart';
import '../../core/design/design_system.dart';
import '../../core/modules/module_registry.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/security/security_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import '../../shared/widgets/update_dialogs.dart';
import '../miniapp_store/miniapp_import_helper.dart';
import 'appearance_screen.dart';
import 'developer_flags_screen.dart';
import 'open_source_notice_screen.dart';

/// Application settings covering theming, privacy & Keystore security,
/// encrypted backups, per-module notification rules, and user data deletion.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  SecurityStatusSnapshot? _securityStatus;
  bool _lockScreenPreview = false;
  int _versionTapCount = 0;
  final Map<String, bool> _moduleNotifStates = {};

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    final sec = ref.read(securityServiceProvider);
    final notif = ref.read(notificationServiceProvider);
    final status = await sec.inspectSecurityStatus();
    final lockPreview = await notif.isLockScreenPreviewAllowed();
    final toggles = <String, bool>{};
    for (final mod in NotificationService.configurableModules) {
      toggles[mod] = await notif.isModuleEnabled(mod);
    }
    if (!mounted) return;
    setState(() {
      _securityStatus = status;
      _lockScreenPreview = lockPreview;
      _moduleNotifStates
        ..clear()
        ..addAll(toggles);
    });
  }

  Future<void> _exportEncryptedBackup() async {
    final passController = TextEditingController();
    final passphrase = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Encrypted Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Protected with PBKDF2-HMAC-SHA256 (120k iterations) + AES-256-GCM.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Backup passphrase (min 8 chars)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, passController.text),
            child: const Text('Encrypt & Save'),
          ),
        ],
      ),
    );
    passController.dispose();
    if (passphrase == null || passphrase.length < 8) {
      if (passphrase != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Passphrase must be at least 8 characters.'),
          ),
        );
      }
      return;
    }

    final db = ref.read(appDatabaseProvider);
    final sec = ref.read(securityServiceProvider);
    final rawJson = await db.exportUserBackupJson();
    final encrypted = await sec.encryptBackup(
      plaintextJson: rawJson,
      passphrase: passphrase,
    );

    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'nexora_backup_${DateTime.now().toUtc().millisecondsSinceEpoch}.nexorabak';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(encrypted);
    await Clipboard.setData(ClipboardData(text: encrypted));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved encrypted backup to ${file.path} (also copied)'),
      ),
    );
  }

  Future<void> _importEncryptedBackup() async {
    final jsonController = TextEditingController();
    final passController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Encrypted Backup'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: jsonController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Encrypted backup JSON envelope',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Backup passphrase',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Decrypt & Restore'),
          ),
        ],
      ),
    );

    final envelope = jsonController.text.trim();
    final pass = passController.text;
    jsonController.dispose();
    passController.dispose();

    if (confirmed != true || envelope.isEmpty) return;

    try {
      final sec = ref.read(securityServiceProvider);
      final db = ref.read(appDatabaseProvider);
      final clearJson = await sec.decryptBackup(
        encryptedEnvelopeJson: envelope,
        passphrase: pass,
      );
      await db.importUserBackupJson(clearJson);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored cleanly.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not decrypt backup. Check passphrase & JSON.'),
          ),
        );
      }
    }
  }

  Future<void> _checkGitHubUpdates() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Checking GitHub for updates...')),
    );
    final report = await ref
        .read(githubUpdateServiceProvider)
        .checkAllUpdates(includeSkipped: true);
    if (!mounted) return;
    if (!report.hasAnyUpdate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('NEXORA and all installed mini-apps are up to date.'),
        ),
      );
      return;
    }
    if (report.appUpdate != null) {
      await showNexoraAppUpdateDialog(context, ref, report.appUpdate!);
    }
    if (mounted && report.miniAppUpdates.isNotEmpty) {
      await showMiniAppUpdatesDialog(context, ref, report.miniAppUpdates);
    }
  }

  Future<void> _confirmClearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Erase all NEXORA data?'),
        content: const Text(
          'This removes notes, events, expenses, bookmarks, mini-app storage, '
          'installed mini-app records, and stored credentials from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Erase Everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final db = ref.read(appDatabaseProvider);
    final sec = ref.read(securityServiceProvider);
    await db.clearAllUserData();
    await sec.deleteAllSecrets();
    await ModuleRegistry.ensureSeeded(db);
    await ref.read(themeModeProvider.notifier).setThemeMode(ThemeMode.system);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All local NEXORA data erased.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final miniAppsCount =
        ref.watch(installedMiniAppsProvider).value?.length ?? 0;

    return NexoraScaffold(
      title: 'Settings',
      subtitle: 'Theme, security, notifications & data',
      showModuleIcon: false,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 108),
          children: [
            ResponsivePageContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: NexoraShapes.spaceSm),
                  const NexoraSectionHeader(
                    title: 'Appearance',
                    subtitle: 'Material 3 adaptive theme persisted locally',
                  ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  NexoraCard(
                    padding: const EdgeInsets.all(NexoraShapes.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              padding: WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: 6),
                              ),
                            ),
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text(
                                  'System',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                icon: Icon(Icons.brightness_auto_outlined,
                                    size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text(
                                  'Light',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                icon: Icon(Icons.light_mode_outlined, size: 16),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text(
                                  'Dark',
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                icon: Icon(Icons.dark_mode_outlined, size: 16),
                              ),
                            ],
                            selected: {themeMode},
                            onSelectionChanged: (selection) {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(selection.first);
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Builder(
                          builder: (context) {
                            final pState = ref.watch(personalizationProvider);
                            final pCtrl =
                                ref.read(personalizationProvider.notifier);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Home Layout',
                                  style: theme.textTheme.labelLarge,
                                ),
                                const SizedBox(height: 6),
                                SegmentedButton<HomeLayoutMode>(
                                  segments: const [
                                    ButtonSegment(
                                      value: HomeLayoutMode.grid,
                                      label: Text('Grid'),
                                      icon: Icon(Icons.grid_view_rounded),
                                    ),
                                    ButtonSegment(
                                      value: HomeLayoutMode.list,
                                      label: Text('List'),
                                      icon: Icon(Icons.view_agenda_outlined),
                                    ),
                                  ],
                                  selected: {pState.homeLayout},
                                  onSelectionChanged: (s) =>
                                      pCtrl.setHomeLayout(s.first),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Icon Size',
                                  style: theme.textTheme.labelLarge,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final preset in IconSizePreset.values)
                                      ChoiceChip(
                                        label: Text(preset.label),
                                        selected: pState.iconSize == preset,
                                        onSelected: (_) =>
                                            pCtrl.setIconSize(preset),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Wallpaper Tint',
                                  style: theme.textTheme.labelLarge,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    for (final tint
                                        in WallpaperTintPreset.values)
                                      ChoiceChip(
                                        label: Text(tint.label),
                                        selected: pState.wallpaperTint == tint,
                                        onSelected: (_) =>
                                            pCtrl.setWallpaperTint(tint),
                                      ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: NexoraShapes.spaceLg),
                  NexoraSectionHeader(
                    title: 'Notifications',
                    subtitle: 'Per-module alerts & lock-screen privacy',
                    actionLabel: 'Inbox',
                    onAction: () => context.push('/notifications'),
                  ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  NexoraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Show details on lock screen'),
                          subtitle: const Text(
                            'Disabled by default to hide sensitive reminders',
                          ),
                          value: _lockScreenPreview,
                          onChanged: (val) async {
                            await ref
                                .read(notificationServiceProvider)
                                .setLockScreenPreviewAllowed(val);
                            setState(() => _lockScreenPreview = val);
                          },
                        ),
                        const Divider(),
                        for (final mod
                            in NotificationService.configurableModules)
                          SwitchListTile(
                            title: Text('Alerts: $mod'),
                            value: _moduleNotifStates[mod] ?? true,
                            onChanged: (val) async {
                              await ref
                                  .read(notificationServiceProvider)
                                  .setModuleEnabled(mod, val);
                              setState(() => _moduleNotifStates[mod] = val);
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: NexoraShapes.spaceLg),
                  const NexoraSectionHeader(
                    title: 'Privacy & Security',
                    subtitle: 'Zero ads, zero trackers, Keystore-backed keys',
                  ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  NexoraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.system_update_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          title: const Text('Check GitHub for Updates'),
                          subtitle: const Text(
                            'Check NEXORA releases & nexora-miniapps registry',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _checkGitHubUpdates,
                        ),
                        const Divider(),
                        ListTile(
                          leading: Icon(
                            Icons.verified_user_outlined,
                            color: theme.colorScheme.secondary,
                          ),
                          title: const Text('Android Keystore & Vault'),
                          subtitle: Text(
                            _securityStatus == null
                                ? 'Inspecting device keystore...'
                                : 'Keystore: ${_securityStatus!.keystoreAvailable ? "Active" : "Desktop/Unavailable"} • '
                                    'SecureStorage: ${_securityStatus!.secureStorageAvailable ? "Ready" : "Error"} • '
                                    'API ${_securityStatus!.apiLevel}',
                          ),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.lock_reset_outlined),
                          title: const Text('Export Encrypted Backup'),
                          subtitle: const Text('AES-256-GCM encrypted archive'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _exportEncryptedBackup,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.restore_outlined),
                          title: const Text('Restore Encrypted Backup'),
                          subtitle: const Text('Decrypt & merge local data'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _importEncryptedBackup,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: NexoraShapes.spaceLg),
                  const NexoraSectionHeader(
                    title: 'Ecosystem & Data Control',
                  ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  NexoraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        if (ref.watch(featureFlagsProvider).auroraThemes) ...[
                          ListTile(
                            leading: const Icon(Icons.palette_outlined),
                            title: const Text('Appearance & Aurora Themes'),
                            subtitle: Text(
                              'Active: ${ref.watch(auroraThemeProvider).name}',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const AppearanceScreen(),
                              ),
                            ),
                          ),
                          const Divider(),
                        ],
                        ListTile(
                          leading: const Icon(Icons.widgets_outlined),
                          title: const Text('Installed Mini-Apps'),
                          subtitle: Text('$miniAppsCount mini-apps registered'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push('/store'),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.file_open_outlined),
                          title: const Text('Import Mini-App (.nexora)'),
                          subtitle: const Text(
                            'Install a local .nexora package or dev folder',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => MiniAppImportHelper
                              .showImportSheetAndInstall(context, ref),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: const Text('Storage & File Manager'),
                          subtitle: const Text(
                            'Inspect local sandbox files & cache',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.push('/files'),
                        ),
                        const Divider(),
                        ListTile(
                          leading: Icon(
                            Icons.delete_forever_outlined,
                            color: theme.colorScheme.error,
                          ),
                          title: Text(
                            'Erase All Local Data',
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                          subtitle: const Text(
                            'Permanently delete user content and stored keys',
                          ),
                          onTap: _confirmClearAllData,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: NexoraShapes.spaceLg),
                  const NexoraSectionHeader(
                    title: 'About & Open-Source Licenses',
                    subtitle: 'Attributions, NOTICE, and package licenses',
                  ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  NexoraCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.description_outlined),
                          title: const Text('Open-Source NOTICE & Attributions'),
                          subtitle: const Text(
                            'llama.cpp (MIT), OpenStreetMap (ODbL), ImageToolbox notice & more',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const OpenSourceNoticeScreen(),
                            ),
                          ),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.gavel_outlined),
                          title: const Text('Flutter & Dart Package Licenses'),
                          subtitle: const Text('Full third-party license texts'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => showLicensePage(
                            context: context,
                            applicationName: 'NEXORA',
                            applicationVersion: '0.1.1+2',
                          ),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.info_outline_rounded),
                          title: const Text('NEXORA Version'),
                          subtitle: const Text('0.1.1+2'),
                          onTap: () {
                            _versionTapCount++;
                            if (_versionTapCount >= 5) {
                              _versionTapCount = 0;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const DeveloperFlagsScreen(),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
