import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Privacy-respecting Communication Center using verified package visibility
/// and explicit Android intents with functional fallbacks when apps are absent.
class CommunicationScreen extends ConsumerStatefulWidget {
  const CommunicationScreen({super.key});

  @override
  ConsumerState<CommunicationScreen> createState() =>
      _CommunicationScreenState();
}

class _CommunicationScreenState extends ConsumerState<CommunicationScreen> {
  final TextEditingController _targetCtrl = TextEditingController();
  final TextEditingController _shareCtrl = TextEditingController();

  bool _whatsappInstalled = false;
  bool _signalInstalled = false;
  bool _telegramInstalled = false;

  @override
  void initState() {
    super.initState();
    _probeApps();
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _shareCtrl.dispose();
    super.dispose();
  }

  Future<void> _probeApps() async {
    final bridge = ref.read(androidPlatformBridgeProvider);
    final wa = await bridge.isPackageInstalled('com.whatsapp');
    final sig = await bridge.isPackageInstalled('org.thoughtcrime.securesms');
    final tg = await bridge.isPackageInstalled('org.telegram.messenger');
    if (mounted) {
      setState(() {
        _whatsappInstalled = wa;
        _signalInstalled = sig;
        _telegramInstalled = tg;
      });
    }
  }

  Future<void> _openMessagingMiniApp(String appId, String label) async {
    final db = ref.read(appDatabaseProvider);
    final installed = await (db.select(db.installedMiniApps)
          ..where((t) => t.id.equals(appId)))
        .getSingleOrNull();
    if (!mounted) return;
    if (installed != null) {
      context.push('/miniapp/${Uri.encodeComponent(appId)}');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label is available to install in the Mini-App Store.'),
          action: SnackBarAction(
            label: 'Open Store',
            onPressed: () => context.push('/store'),
          ),
        ),
      );
    }
  }

  Future<void> _launchAction({
    required String actionType,
    required String rawTarget,
  }) async {
    final clean = rawTarget.trim();
    final bridge = ref.read(androidPlatformBridgeProvider);
    final digits = clean.replaceAll(RegExp(r'[^0-9+]'), '');

    String uriString;
    String? pkg;
    switch (actionType) {
      case 'phone':
        uriString = 'tel:$digits';
      case 'sms':
        uriString = 'smsto:$digits';
      case 'whatsapp':
        final waDigits = digits.replaceAll('+', '');
        uriString = waDigits.isEmpty
            ? 'https://wa.me/'
            : 'https://wa.me/$waDigits';
        pkg = _whatsappInstalled ? 'com.whatsapp' : null;
      case 'telegram':
        uriString = clean.startsWith('@')
            ? 'https://t.me/${clean.substring(1)}'
            : 'https://t.me/';
        pkg = _telegramInstalled ? 'org.telegram.messenger' : null;
      case 'signal':
        uriString = 'https://signal.me/#p/$digits';
        pkg = _signalInstalled ? 'org.thoughtcrime.securesms' : null;
      case 'email':
        uriString = 'mailto:$clean';
      default:
        return;
    }

    var launched = await bridge.launchExternalIntent(uriString, packageName: pkg);
    if (!launched) {
      final parsed = Uri.tryParse(uriString);
      if (parsed != null) {
        launched = await launchUrl(parsed, mode: LaunchMode.externalApplication);
      }
    }

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Target app unavailable; opened fallback or use Share instead.',
          ),
        ),
      );
    }
  }

  Future<void> _saveShortcut() async {
    final labelCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: _targetCtrl.text.trim());
    var type = 'phone';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Contact Shortcut'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Name / Label'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Channel'),
                items: const [
                  DropdownMenuItem(value: 'phone', child: Text('Phone Call')),
                  DropdownMenuItem(value: 'sms', child: Text('SMS')),
                  DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp')),
                  DropdownMenuItem(value: 'telegram', child: Text('Telegram')),
                  DropdownMenuItem(value: 'signal', child: Text('Signal')),
                  DropdownMenuItem(value: 'email', child: Text('Email')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => type = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone number, @handle, or email',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final label = labelCtrl.text.trim();
    final target = targetCtrl.text.trim();
    labelCtrl.dispose();
    targetCtrl.dispose();
    if (ok != true || label.isEmpty || target.isEmpty) return;

    await ref.read(appDatabaseProvider).into(
          ref.read(appDatabaseProvider).communicationShortcuts,
        ).insert(
          CommunicationShortcutsCompanion.insert(
            label: label,
            actionType: type,
            target: target,
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final shortcutsStream = db.select(db.communicationShortcuts).watch();
    final theme = Theme.of(context);

    return NexoraScaffold(
      moduleId: 'communication',
      title: 'Communication Center',
      subtitle: 'Permission-safe intents & shortcuts',
      body: SafeArea(
        child: ResponsivePageContainer(
          child: ListView(
            padding: const EdgeInsets.only(bottom: NexoraTokens.spaceXl),
            children: [
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Direct Launch & App Availability',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'NEXORA never reads your device contacts, SMS, or call history. '
                        'Detected apps — WhatsApp: ${_whatsappInstalled ? "Installed" : "Fallback to wa.me"} • '
                        'Signal: ${_signalInstalled ? "Installed" : "Fallback"} • '
                        'Telegram: ${_telegramInstalled ? "Installed" : "Fallback"}',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.forum_outlined, size: 18),
                            label: const Text('Open WhatsApp Web'),
                            onPressed: () => _openMessagingMiniApp(
                              'com.nexora.miniapp.whatsapp',
                              'WhatsApp Web',
                            ),
                          ),
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.send_rounded, size: 18),
                            label: const Text('Open Telegram Web'),
                            onPressed: () => _openMessagingMiniApp(
                              'com.nexora.miniapp.telegram',
                              'Telegram Web',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _targetCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Phone number, @username, or email',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.phone_outlined),
                            label: const Text('Phone'),
                            onPressed: () => _launchAction(
                              actionType: 'phone',
                              rawTarget: _targetCtrl.text,
                            ),
                          ),
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.sms_outlined),
                            label: const Text('SMS'),
                            onPressed: () => _launchAction(
                              actionType: 'sms',
                              rawTarget: _targetCtrl.text,
                            ),
                          ),
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('WhatsApp'),
                            onPressed: () => _launchAction(
                              actionType: 'whatsapp',
                              rawTarget: _targetCtrl.text,
                            ),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.send_outlined),
                            label: const Text('Telegram'),
                            onPressed: () => _launchAction(
                              actionType: 'telegram',
                              rawTarget: _targetCtrl.text,
                            ),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.security_outlined),
                            label: const Text('Signal'),
                            onPressed: () => _launchAction(
                              actionType: 'signal',
                              rawTarget: _targetCtrl.text,
                            ),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.email_outlined),
                            label: const Text('Email'),
                            onPressed: () => _launchAction(
                              actionType: 'email',
                              rawTarget: _targetCtrl.text,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: NexoraTokens.spaceMd),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Quick Share', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _shareCtrl,
                              decoration: const InputDecoration(
                                isDense: true,
                                hintText: 'Message to share via Android sheet...',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              final txt = _shareCtrl.text.trim();
                              if (txt.isNotEmpty) {
                                SharePlus.instance.share(ShareParams(text: txt));
                              }
                            },
                            child: const Text('Share'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: NexoraTokens.spaceLg),
              NexoraSectionHeader(
                title: 'Saved Contact Shortcuts',
                subtitle: 'Stored explicitly in local NEXORA database',
                actionLabel: 'Add',
                onAction: _saveShortcut,
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<CommunicationShortcut>>(
                stream: shortcutsStream,
                builder: (context, snap) {
                  final list = snap.data ?? const [];
                  if (list.isEmpty) {
                    return NexoraEmptyState(
                      icon: Icons.contacts_outlined,
                      title: 'No shortcuts added',
                      message:
                          'Add explicit shortcuts here instead of granting contacts permission.',
                      actionLabel: 'Add Shortcut',
                      onAction: _saveShortcut,
                    );
                  }
                  return Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final sc = list[i];
                        return ListTile(
                          leading: const Icon(Icons.person_outline_rounded),
                          title: Text(sc.label),
                          subtitle: Text('${sc.actionType.toUpperCase()} • ${sc.target}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => (db.delete(db.communicationShortcuts)
                                  ..where((t) => t.id.equals(sc.id)))
                                .go(),
                          ),
                          onTap: () => _launchAction(
                            actionType: sc.actionType,
                            rawTarget: sc.target,
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
