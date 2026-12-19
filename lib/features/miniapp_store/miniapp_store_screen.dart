import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/design/design_system.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../core/miniapp_registry/miniapp_registry_service.dart';
import '../../platform/android/nexora_webview_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import '../../shared/widgets/update_dialogs.dart';
import 'create_miniapp_screen.dart';
import 'miniapp_import_helper.dart';
import 'permission_consent_sheet.dart';

/// Mini-App Store supporting browsing, search, category filtering, verified
/// `.nexora` package installation, local `.nexora` import, updates, rollback,
/// enable/disable, uninstall, and installation logs.
class MiniAppStoreScreen extends ConsumerStatefulWidget {
  const MiniAppStoreScreen({super.key});

  @override
  ConsumerState<MiniAppStoreScreen> createState() => _MiniAppStoreScreenState();
}

class _MiniAppStoreScreenState extends ConsumerState<MiniAppStoreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  List<RegistryAppEntry> _catalog = const [];
  String _selectedCategory = 'all';
  String? _statusNotice;
  bool _syncing = true;
  final Set<String> _busyApps = {};

  static const _categories = [
    'all',
    'featured',
    'social',
    'productivity',
    'utilities',
    'education',
    'shopping',
    'web-apps',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAndSync();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAndSync() async {
    final registry = ref.read(miniAppRegistryProvider);
    final cached = await registry.loadCachedOrBundled();
    if (mounted) {
      setState(() => _catalog = cached);
    }
    final synced = await registry.syncCatalog();
    if (mounted) {
      setState(() {
        _catalog = synced.entries;
        _statusNotice = synced.statusNotice;
        _syncing = false;
      });
      if (!synced.fromCache) {
        final updates = await ref
            .read(githubUpdateServiceProvider)
            .checkMiniAppUpdates(syncRemote: false);
        if (mounted && updates.isNotEmpty) {
          await showMiniAppUpdatesDialog(context, ref, updates);
        }
      }
    }
  }

  Future<void> _installEntry(RegistryAppEntry entry) async {
    setState(() => _busyApps.add(entry.id));
    final installer = ref.read(miniAppInstallerProvider);
    final registry = ref.read(miniAppRegistryProvider);
    final notif = ref.read(notificationServiceProvider);

    try {
      if (entry.type == 'external') {
        await installer.installExternalDescriptor(
          id: entry.id,
          name: entry.name,
          version: entry.version,
          developer: entry.developer,
          description: entry.description,
          entryUrl: entry.packageUrl,
          license: entry.license,
          permissions: entry.permissions,
          sourceUrl: entry.sourceRepo,
        );
      } else if (entry.type == 'webapp' && entry.packageSizeBytes == 0) {
        final startUri = Uri.parse(entry.packageUrl);
        final host = startUri.host;
        final bareHost = host.startsWith('www.') ? host.substring(4) : (host.startsWith('m.') ? host.substring(2) : host);
        final manifest = MiniAppManifest.parseJson(jsonEncode({
          'schemaVersion': 2,
          'id': entry.id,
          'name': entry.name,
          'version': entry.version,
          'developer': entry.developer,
          'description': entry.description,
          'type': 'webapp',
          'kind': 'web-shell',
          'category': entry.category,
          'startUrl': entry.packageUrl,
          'allowedHosts': [host, bareHost, '*.$bareHost'],
          'permissions': entry.permissions,
          'license': entry.license,
        }));
        if (ref.read(featureFlagsProvider).permissionCenter && mounted) {
          final ok = await showPermissionConsentSheet(
            context: context,
            manifest: manifest,
            trustLevel: entry.id.startsWith('social.')
                ? MiniAppTrustLevel.official
                : MiniAppTrustLevel.community,
          );
          if (!ok) return;
        }
        await installer.installWebShellManifest(
          manifest,
          sourceUrl: entry.sourceRepo,
        );
      } else {
        final bytes = await registry.fetchPackageBytes(entry);
        await installer.installFromBytes(
          packageBytes: bytes,
          expectedSha256: entry.sha256,
          sourceUrl: entry.packageUrl,
        );
      }

      await notif.notify(
        moduleId: 'miniapp_store',
        title: 'Mini-App Installed',
        body: '${entry.name} v${entry.version} verified and ready.',
        route: '/miniapp/${Uri.encodeComponent(entry.id)}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Installed ${entry.name} v${entry.version}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Install failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyApps.remove(entry.id));
    }
  }

  Future<void> _importLocalPackage() {
    return MiniAppImportHelper.showImportSheetAndInstall(context, ref);
  }

  void _showEntryDetails(
    RegistryAppEntry entry,
    InstalledMiniApp? installed,
  ) {
    final theme = Theme.of(context);
    showNexoraSheet<void>(
      context: context,
      builder: (ctx) => NexoraSheet(
        title: entry.name,
        subtitle: '${entry.developer} • v${entry.version} • ${entry.license}',
        trailing: NexoraMiniAppAvatar(
          appId: entry.id,
          name: entry.name,
          iconPath: installed?.iconPath,
          size: 42,
        ),
        child: Padding(
          padding: const EdgeInsets.all(NexoraShapes.spaceMd),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusBadge(
                    label: entry.offlineCapable ? 'Offline Ready' : 'Online',
                    icon: entry.offlineCapable
                        ? Icons.offline_pin_outlined
                        : Icons.wifi_outlined,
                    color: entry.offlineCapable
                        ? NexoraColors.success(theme.brightness)
                        : theme.colorScheme.tertiary,
                  ),
                  StatusBadge(
                    label: entry.packageSizeBytes > 0
                        ? '${(entry.packageSizeBytes / 1024).toStringAsFixed(1)} KB'
                        : 'External Bridge',
                    icon: Icons.inventory_2_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  StatusBadge(
                    label: 'Host >= 0.1.0',
                    icon: Icons.verified_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(entry.description, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 16),
              Text('Declared Permissions', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              if (entry.permissions.isEmpty)
                const Text('No native bridge permissions requested.')
              else
                for (final p in entry.permissions)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_outline, size: 18),
                    title: Text(MiniAppPermissionCatalog.labelFor(p)),
                    subtitle: Text(MiniAppPermissionCatalog.descriptionFor(p)),
                  ),
              const SizedBox(height: 12),
              Text('SHA-256 Digest', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              SelectableText(
                entry.sha256,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (installed != null)
                    FilledButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Launch'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.push(
                          '/miniapp/${Uri.encodeComponent(installed.id)}',
                        );
                      },
                    )
                  else
                    FilledButton.icon(
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Install'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _installEntry(entry);
                      },
                    ),
                  if (entry.sourceRepo != null)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.code_rounded),
                      label: const Text('Source Repo'),
                      onPressed: () => launchUrl(
                        Uri.parse(entry.sourceRepo!),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.flag_outlined),
                    label: const Text('Report Issue'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _reportEntryIssue(entry);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reportEntryIssue(RegistryAppEntry entry) async {
    final noteCtrl = TextEditingController();
    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Report ${entry.name}'),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Describe security or compatibility issue',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log Report'),
          ),
        ],
      ),
    );
    final text = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (submit != true || text.isEmpty) return;

    await ref.read(appDatabaseProvider).recordActivity(
          moduleId: 'miniapp_store',
          actionTitle: 'Reported issue on ${entry.name}',
          subtitle: text,
          route: '/store',
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Issue logged locally. Review repository issues to submit publicly.'),
        ),
      );
    }
  }

  Future<void> _showRepositoriesSheet() async {
    final reg = ref.read(miniAppRegistryProvider);
    var repos = await reg.getRepositories();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mini-App Repositories',
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final nameCtrl = TextEditingController();
                        final urlCtrl = TextEditingController();
                        var tier = RepositoryTrustTier.community;
                        final ok = await showDialog<bool>(
                          context: ctx,
                          builder: (dCtx) => StatefulBuilder(
                            builder: (dCtx, setDlg) => AlertDialog(
                              title: const Text('Add Repository'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: nameCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Repository Name',
                                    ),
                                  ),
                                  TextField(
                                    controller: urlCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'HTTPS Registry JSON URL',
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<RepositoryTrustTier>(
                                    initialValue: tier,
                                    decoration: const InputDecoration(
                                      labelText: 'Trust Tier',
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: RepositoryTrustTier.community,
                                        child: Text('Community'),
                                      ),
                                      DropdownMenuItem(
                                        value: RepositoryTrustTier.unverified,
                                        child: Text('Unverified'),
                                      ),
                                    ],
                                    onChanged: (v) =>
                                        setDlg(() => tier = v ?? tier),
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dCtx, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(dCtx, true),
                                  child: const Text('Add'),
                                ),
                              ],
                            ),
                          ),
                        );
                        if (ok == true && urlCtrl.text.trim().isNotEmpty) {
                          try {
                            await reg.addRepository(
                              name: nameCtrl.text,
                              registryUrl: urlCtrl.text,
                              trustTier: tier,
                            );
                            repos = await reg.getRepositories();
                            setSheet(() {});
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text('$e')),
                              );
                            }
                          }
                        }
                        nameCtrl.dispose();
                        urlCtrl.dispose();
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final r in repos)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${r.name} (${r.trustTier.label})'),
                    subtitle: Text(
                      r.registryUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    value: r.enabled,
                    secondary: r.id == MiniAppRegistryService.officialRepository.id
                        ? const Icon(Icons.verified_rounded)
                        : IconButton(
                            tooltip: 'Remove',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await reg.removeRepository(r.id);
                              repos = await reg.getRepositories();
                              setSheet(() {});
                            },
                          ),
                    onChanged: (val) async {
                      await reg.toggleRepository(r.id, val);
                      repos = await reg.getRepositories();
                      setSheet(() {});
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    _loadAndSync();
  }

  Future<void> _showLogsDialog() async {
    final logs = await ref.read(miniAppInstallerProvider).getInstallLogs();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Installation & Rollback Logs'),
        content: SizedBox(
          width: 420,
          height: 320,
          child: logs.isEmpty
              ? const Center(child: Text('No installation events recorded yet.'))
              : ListView.separated(
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (ctx, idx) {
                    final log = logs[idx];
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        log.success
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        color: log.success
                            ? NexoraColors.success(Theme.of(ctx).brightness)
                            : Theme.of(ctx).colorScheme.error,
                      ),
                      title: Text('${log.action.toUpperCase()} • ${log.appId}'),
                      subtitle: Text('v${log.version} — ${log.message}'),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final installedAsync = ref.watch(installedMiniAppsProvider);
    final installedList = installedAsync.value ?? const <InstalledMiniApp>[];
    final installedById = {for (final a in installedList) a.id: a};

    final query = _searchController.text.trim().toLowerCase();
    final filteredCatalog = _catalog.where((e) {
      final matchesCat = switch (_selectedCategory) {
        'all' => true,
        'featured' => e.isFeatured,
        _ => e.category == _selectedCategory,
      };
      if (!matchesCat) return false;
      if (query.isEmpty) return true;
      return e.name.toLowerCase().contains(query) ||
          e.description.toLowerCase().contains(query) ||
          e.developer.toLowerCase().contains(query);
    }).toList();

    return NexoraScaffold(
      moduleId: 'miniapp_store',
      title: 'Mini-App Store',
      subtitle: 'Discover & manage sandboxed .nexora apps',
      actions: [
        if (ref.watch(featureFlagsProvider).customMiniApps)
          IconButton(
            tooltip: 'Create Mini-App',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CreateMiniAppScreen(),
              ),
            ),
            icon: const Icon(Icons.add_box_outlined),
          ),
        IconButton(
          tooltip: 'Mini-App Studio',
          onPressed: () => context.push('/studio'),
          icon: const Icon(Icons.construction_rounded),
        ),
        IconButton(
          tooltip: 'Repositories',
          onPressed: _showRepositoriesSheet,
          icon: const Icon(Icons.dns_outlined),
        ),
        IconButton(
          tooltip: 'Import local .nexora',
          onPressed: _importLocalPackage,
          icon: const Icon(Icons.file_open_outlined),
        ),
        IconButton(
          tooltip: 'Installation logs',
          onPressed: _showLogsDialog,
          icon: const Icon(Icons.receipt_long_outlined),
        ),
        IconButton(
          tooltip: 'Refresh registry',
          onPressed: () {
            setState(() => _syncing = true);
            _loadAndSync();
          },
          icon: const Icon(Icons.sync_rounded),
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        tabs: [
          const Tab(text: 'Discover'),
          Tab(text: 'Installed (${installedList.length})'),
        ],
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            // Discover tab
            ResponsivePageContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: NexoraShapes.spaceSm),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search mini-apps, developers, categories...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  if (_syncing) const LinearProgressIndicator(minHeight: 2),
                  if (_statusNotice != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _statusNotice!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: NexoraShapes.spaceSm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: NexoraChip(
                            label: 'Import',
                            icon: Icons.file_open_outlined,
                            onSelected: _importLocalPackage,
                          ),
                        ),
                        for (final cat in _categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: NexoraChip(
                              label: cat,
                              selected: _selectedCategory == cat,
                              onSelected: () =>
                                  setState(() => _selectedCategory = cat),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: NexoraShapes.spaceMd),
                  Expanded(
                    child: filteredCatalog.isEmpty
                        ? const NexoraEmptyState(
                            icon: Icons.storefront_outlined,
                            title: 'No matching mini-apps',
                            message:
                                'Adjust your filter or import a local .nexora package.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: filteredCatalog.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, idx) {
                              final entry = filteredCatalog[idx];
                              final installed = installedById[entry.id];
                              final hasUpdate = installed != null &&
                                  SemVer.parse(installed.version) <
                                      SemVer.parse(entry.version);
                              final busy = _busyApps.contains(entry.id);
                              return NexoraCard(
                                onTap: () =>
                                    _showEntryDetails(entry, installed),
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        NexoraMiniAppAvatar(
                                          appId: entry.id,
                                          name: entry.name,
                                          iconPath: installed?.iconPath,
                                          size: 42,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            entry.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                        ),
                                        StatusBadge(
                                          label: entry.offlineCapable
                                              ? 'Offline'
                                              : 'Online',
                                          icon: entry.offlineCapable
                                              ? Icons.offline_bolt_outlined
                                              : Icons.wifi_outlined,
                                          color: entry.offlineCapable
                                              ? NexoraColors.success(
                                                  Theme.of(context).brightness,
                                                )
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .tertiary,
                                        ),
                                      ],
                                    ),
                                        const SizedBox(height: 4),
                                        Text(
                                          entry.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              'v${entry.version} • ${entry.developer} • ${entry.license}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                            if (busy)
                                              const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            else if (installed == null ||
                                                hasUpdate)
                                              FilledButton.tonal(
                                                onPressed: () =>
                                                    _installEntry(entry),
                                                child: Text(
                                                  hasUpdate
                                                      ? 'Update'
                                                      : 'Install',
                                                ),
                                              )
                                            else
                                              OutlinedButton(
                                                onPressed: () => context.push(
                                                  '/miniapp/${Uri.encodeComponent(installed.id)}',
                                                ),
                                                child: const Text('Open'),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                            },
                          ),
                  ),
                ],
              ),
            ),

            // Installed management tab
            ResponsivePageContainer(
              child: installedList.isEmpty
                  ? Center(
                      child: NexoraEmptyState(
                        icon: Icons.widgets_outlined,
                        title: 'No installed mini-apps',
                        message:
                            'Install from Discover or import a verified .nexora archive from storage.',
                        actionLabel: 'Import .nexora File',
                        onAction: _importLocalPackage,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        vertical: NexoraShapes.spaceMd,
                      ),
                      itemCount: installedList.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, idx) {
                        final app = installedList[idx];
                        final installer = ref.read(miniAppInstallerProvider);
                        final perms =
                            (jsonDecode(app.permissionsJson) as List<dynamic>)
                                .whereType<String>()
                                .toList();
                        return NexoraCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  NexoraMiniAppAvatar(
                                    appId: app.id,
                                    name: app.name,
                                    iconPath: app.iconPath,
                                    size: 44,
                                    enabled: app.isEnabled,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          app.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        Text(
                                          'v${app.version} • ${app.type} • ${app.license}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                    Switch(
                                      value: app.isEnabled,
                                      onChanged: (val) async {
                                        if (!val) {
                                          await ref
                                              .read(miniAppSessionManagerProvider)
                                              .closeSession(app.id);
                                        }
                                        await installer.setEnabled(app.id, val);
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  perms.isEmpty
                                      ? 'Permissions: None'
                                      : 'Permissions: ${perms.join(', ')}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton(
                                      onPressed: app.isEnabled
                                          ? () => context.push(
                                                '/miniapp/${Uri.encodeComponent(app.id)}',
                                              )
                                          : null,
                                      child: const Text('Run'),
                                    ),
                                    if (app.previousVersion != null)
                                      OutlinedButton(
                                        onPressed: () async {
                                          try {
                                            await installer.rollback(app.id);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Rolled back to v${app.previousVersion}',
                                                  ),
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(content: Text('$e')),
                                              );
                                            }
                                          }
                                        },
                                        child: Text(
                                          'Rollback (v${app.previousVersion})',
                                        ),
                                      ),
                                    if (ref
                                        .watch(featureFlagsProvider)
                                        .permissionCenter)
                                      OutlinedButton(
                                        onPressed: () =>
                                            Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                MiniAppPermissionCenterScreen(
                                              app: app,
                                              permissions: perms,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Permissions'),
                                      ),
                                    if (app.type == 'webapp')
                                      OutlinedButton(
                                        onPressed: () async {
                                          final db = ref.read(appDatabaseProvider);
                                          final messenger =
                                              ScaffoldMessenger.of(context);
                                          await db.setSetting(
                                            'miniapp_fab_visible_${app.id}',
                                            'true',
                                          );
                                          await db.setSetting(
                                            'miniapp_fab_pos_${app.id}',
                                            '',
                                          );
                                          if (context.mounted) {
                                            messenger.showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Restored floating handle for ${app.name}',
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        child: const Text('Reset Handle'),
                                      ),
                                    OutlinedButton(
                                      onPressed: () async {
                                        final confirmed = await showDialog<bool>(
                                          context: context,
                                          builder: (dlgCtx) => AlertDialog(
                                            title: Text('Uninstall ${app.name}?'),
                                            content: Text(
                                              'Uninstalling ${app.name} will permanently remove the mini-app, its isolated cookies, IndexedDB storage, and active linked-device sessions inside NEXORA. You may need to log in or link your device again if you reinstall later.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(dlgCtx, false),
                                                child: const Text('Cancel'),
                                              ),
                                              FilledButton(
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      Theme.of(dlgCtx)
                                                          .colorScheme
                                                          .error,
                                                  foregroundColor:
                                                      Theme.of(dlgCtx)
                                                          .colorScheme
                                                          .onError,
                                                ),
                                                onPressed: () =>
                                                    Navigator.pop(dlgCtx, true),
                                                child: const Text('Uninstall'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirmed != true) return;
                                        await ref
                                            .read(miniAppSessionManagerProvider)
                                            .closeSession(app.id);
                                        final safeProfile =
                                            'nexora_app_${app.id.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';
                                        await NexoraWebViewBridge.instance
                                            .clearProfile(safeProfile);
                                        await installer.uninstall(app.id);
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content:
                                                  Text('Uninstalled ${app.name}'),
                                            ),
                                          );
                                        }
                                      },
                                      child: const Text('Uninstall'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
