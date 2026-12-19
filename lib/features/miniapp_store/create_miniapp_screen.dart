import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'miniapp_import_helper.dart';
import 'permission_consent_sheet.dart';

/// Builds a prefilled GitHub issue submission URL for `nexora-miniapps`.
/// Returns a record with `(url, copiedToClipboard)` — falls back to the blank
/// template URL if the encoded URL would exceed 6000 characters.
({Uri url, bool exceedsLimit}) buildCommunityIssueUrl(MiniAppManifest manifest) {
  const base =
      'https://github.com/margacis2/nexora-miniapps/issues/new?template=submit-miniapp.yml';
  final jsonText = const JsonEncoder.withIndent('  ').convert(manifest.toJson());
  final full = Uri.parse(
    '$base'
    '&title=${Uri.encodeQueryComponent("[Submit] ${manifest.name}")}'
    '&app_name=${Uri.encodeQueryComponent(manifest.name)}'
    '&app_id=${Uri.encodeQueryComponent(manifest.id)}'
    '&start_url=${Uri.encodeQueryComponent(manifest.startUrl ?? manifest.entry)}'
    '&manifest_json=${Uri.encodeQueryComponent(jsonText)}',
  );
  if (full.toString().length > 6000) {
    return (url: Uri.parse(base), exceedsLimit: true);
  }
  return (url: full, exceedsLimit: false);
}

/// Phase 6 screen allowing users to create custom local mini-apps from an HTTPS
/// URL, local `.nexora` archive, or pasted manifest JSON, and share manifests
/// to the community registry via GitHub issue templates (no tokens embedded).
class CreateMiniAppScreen extends ConsumerStatefulWidget {
  const CreateMiniAppScreen({super.key});

  @override
  ConsumerState<CreateMiniAppScreen> createState() =>
      _CreateMiniAppScreenState();
}

class _CreateMiniAppScreenState extends ConsumerState<CreateMiniAppScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _urlCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _jsonCtrl = TextEditingController();
  String _accentHex = '#4F46E5';
  String? _error;

  static const _accents = [
    '#4F46E5',
    '#06B6D4',
    '#EC4899',
    '#10B981',
    '#F59E0B',
    '#EF4444',
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _urlCtrl.dispose();
    _nameCtrl.dispose();
    _jsonCtrl.dispose();
    super.dispose();
  }

  MiniAppManifest _buildManifestFromUrl() {
    final rawUrl = _urlCtrl.text.trim();
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
      throw const FormatException('Please enter a valid https:// URL.');
    }
    final host = uri.host.toLowerCase();
    final slug = host
        .replaceAll(RegExp(r'[^a-z0-9]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final name = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : host.replaceFirst(RegExp(r'^www\.'), '');
    final jsonMap = {
      'schemaVersion': 2,
      'id': 'local.$slug',
      'name': name.length > 80 ? name.substring(0, 80) : name,
      'version': '1.0.0',
      'developer': 'Local User',
      'description': 'Custom web-shell mini-app for $host',
      'type': 'webapp',
      'kind': 'web-shell',
      'category': 'web-apps',
      'startUrl': uri.toString(),
      'allowedHosts': [host, '*.$host'],
      'permissions': ['internet'],
      'theme': {'accent': _accentHex},
      'license': 'MIT',
    };
    return MiniAppManifest.parseJson(jsonEncode(jsonMap));
  }

  Future<void> _installValidated(MiniAppManifest manifest) async {
    final ok = await showPermissionConsentSheet(
      context: context,
      manifest: manifest,
      trustLevel: MiniAppTrustLevel.local,
      confirmLabel: 'Install Local App',
    );
    if (!ok || !mounted) return;
    await ref.read(miniAppInstallerProvider).installWebShellManifest(
          manifest,
          sourceUrl: 'local:custom',
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Installed ${manifest.name}')),
    );
    Navigator.pop(context);
  }

  Future<void> _submitUrl() async {
    try {
      setState(() => _error = null);
      final manifest = _buildManifestFromUrl();
      await _installValidated(manifest);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _submitJson() async {
    try {
      setState(() => _error = null);
      final manifest = MiniAppManifest.parseJson(_jsonCtrl.text.trim());
      await _installValidated(manifest);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _shareToCommunity(MiniAppManifest manifest) async {
    final res = buildCommunityIssueUrl(manifest);
    if (res.exceedsLimit) {
      final jsonText =
          const JsonEncoder.withIndent('  ').convert(manifest.toJson());
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('JSON copied to clipboard (too long for URL).'),
          ),
        );
      }
    }
    await launchUrl(res.url, mode: LaunchMode.inAppBrowserView);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Mini-App'),
        actions: [
          IconButton(
            tooltip: 'Import .nexora file',
            icon: const Icon(Icons.file_open_outlined),
            onPressed: () =>
                MiniAppImportHelper.showImportSheetAndInstall(context, ref),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Website URL'),
            Tab(text: 'Manifest JSON'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.all(NexoraShapes.spaceMd),
            children: [
              if (_error != null) ...[
                NexoraCard(
                  child: Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Website URL (https:// only)',
                  hintText: 'https://example.com/',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'App Name (optional)',
                  hintText: 'Example App',
                ),
              ),
              const SizedBox(height: 16),
              const Text('Accent Color'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final hex in _accents)
                    ChoiceChip(
                      label: Text(hex),
                      selected: _accentHex == hex,
                      onSelected: (_) => setState(() => _accentHex = hex),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                label: const Text('Validate & Install'),
                onPressed: _submitUrl,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share to Community Registry'),
                onPressed: () {
                  try {
                    setState(() => _error = null);
                    _shareToCommunity(_buildManifestFromUrl());
                  } catch (e) {
                    setState(() => _error = e.toString());
                  }
                },
              ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.all(NexoraShapes.spaceMd),
            children: [
              if (_error != null) ...[
                NexoraCard(
                  child: Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _jsonCtrl,
                maxLines: 12,
                decoration: const InputDecoration(
                  labelText: 'Manifest v2 JSON',
                  alignLabelWithHint: true,
                  hintText: '{"schemaVersion": 2, "id": "local.demo", ...}',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Validate & Install JSON'),
                onPressed: _submitJson,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
