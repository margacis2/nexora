import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

class _ChatMessage {
  const _ChatMessage({required this.role, required this.text});
  final String role;
  final String text;
}

/// AI Center integrating local inference servers (llama.cpp / Ollama / MLC HTTP),
/// external local AI app detection, local model storage/RAM estimation, and
/// optional encrypted cloud API providers with explicit consent.
class AiCenterScreen extends ConsumerStatefulWidget {
  const AiCenterScreen({super.key});

  @override
  ConsumerState<AiCenterScreen> createState() => _AiCenterScreenState();
}

class _AiCenterScreenState extends ConsumerState<AiCenterScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final TextEditingController _promptCtrl = TextEditingController();
  final List<_ChatMessage> _messages = [];
  String? _selectedProviderId;
  bool _sending = false;

  bool _pocketPalInstalled = false;
  bool _laylaInstalled = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _detectExternalAiApps();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _detectExternalAiApps() async {
    final bridge = ref.read(androidPlatformBridgeProvider);
    final pocket = await bridge.isPackageInstalled('com.pocketpalai');
    final layla = await bridge.isPackageInstalled('com.layla');
    if (mounted) {
      setState(() {
        _pocketPalInstalled = pocket;
        _laylaInstalled = layla;
      });
    }
  }

  Future<void> _addProviderDialog() async {
    final nameCtrl = TextEditingController(text: 'Local Ollama / llama.cpp');
    final urlCtrl = TextEditingController(text: 'http://127.0.0.1:11434');
    final modelCtrl = TextEditingController(text: 'llama3.2');
    final keyCtrl = TextEditingController();
    var kind = 'local_http';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Configure AI Provider'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration: const InputDecoration(labelText: 'Provider Type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'local_http',
                      child: Text('Local Server (Ollama / llama.cpp)'),
                    ),
                    DropdownMenuItem(
                      value: 'cloud_openai',
                      child: Text('Optional Cloud (OpenAI-compatible HTTPS)'),
                    ),
                    DropdownMenuItem(
                      value: 'cloud_gemini',
                      child: Text('Optional Cloud (Gemini REST API)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setModalState(() {
                        kind = v;
                        if (v == 'cloud_openai') {
                          nameCtrl.text = 'OpenAI-Compatible';
                          urlCtrl.text = 'https://api.openai.com/v1';
                          modelCtrl.text = 'gpt-4o-mini';
                        } else if (v == 'cloud_gemini') {
                          nameCtrl.text = 'Gemini API';
                          urlCtrl.text =
                              'https://generativelanguage.googleapis.com/v1beta';
                          modelCtrl.text = 'gemini-2.5-flash';
                        } else {
                          nameCtrl.text = 'Local Ollama / llama.cpp';
                          urlCtrl.text = 'http://127.0.0.1:11434';
                          modelCtrl.text = 'llama3.2';
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Display Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(labelText: 'Base URL'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Model Name'),
                ),
                if (kind != 'local_http') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: keyCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'API Key (stored encrypted in Keystore)',
                    ),
                  ),
                ],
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final name = nameCtrl.text.trim();
    final url = urlCtrl.text.trim();
    final model = modelCtrl.text.trim();
    final key = keyCtrl.text.trim();
    nameCtrl.dispose();
    urlCtrl.dispose();
    modelCtrl.dispose();
    keyCtrl.dispose();
    if (ok != true || name.isEmpty || url.isEmpty) return;

    final id = 'prov_${DateTime.now().millisecondsSinceEpoch}';
    String? apiKeyRef;
    if (key.isNotEmpty) {
      apiKeyRef = 'ai_key_$id';
      await ref.read(securityServiceProvider).writeSecret(apiKeyRef, key);
    }

    await ref.read(appDatabaseProvider).into(
          ref.read(appDatabaseProvider).aiProviders,
        ).insert(
          AiProvidersCompanion.insert(
            id: id,
            name: name,
            kind: kind,
            baseUrl: Value(url),
            modelName: Value(model),
            apiKeyRef: Value(apiKeyRef),
            requiresConsent: Value(kind != 'local_http'),
            createdAt: DateTime.now().toUtc(),
          ),
        );
    setState(() => _selectedProviderId = id);
  }

  Future<void> _importLocalModelMetadata() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select local GGUF / ONNX / MLC model file',
    );
    if (picked == null) return;
    final bytes = (await picked.length()) ?? 0;
    // Rough inference memory heuristic: model size * 1.25 + 512 MB KV/runtime overhead
    final ramEstimate = (bytes * 1.25).round() + 512 * 1024 * 1024;
    final ext = (picked.extension ?? 'bin').toUpperCase();
    final quantMatch = RegExp(r'(Q\d+_[A-Z0-9_]+|F16|INT4|INT8)', caseSensitive: false)
        .firstMatch(picked.name);

    await ref.read(appDatabaseProvider).into(
          ref.read(appDatabaseProvider).localAiModels,
        ).insert(
          LocalAiModelsCompanion.insert(
            id: 'model_${DateTime.now().millisecondsSinceEpoch}',
            name: picked.name,
            filePath: picked.path ?? picked.uri.toString(),
            format: ext,
            sizeBytes: bytes,
            estimatedRamBytes: ramEstimate,
            quantization: Value(quantMatch?.group(0)?.toUpperCase() ?? 'unknown'),
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<void> _sendPrompt(AiProvider provider) async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) return;

    if (provider.kind != 'local_http' && provider.requiresConsent) {
      final agree = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cloud AI Privacy Notice'),
          content: Text(
            'This prompt will be sent over HTTPS to "${provider.name}". '
            'NEXORA never uploads local files or other chats automatically.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send Prompt'),
            ),
          ],
        ),
      );
      if (agree != true) return;
    }

    _promptCtrl.clear();
    setState(() {
      _messages.add(_ChatMessage(role: 'user', text: prompt));
      _sending = true;
    });

    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 10)));
      final apiKey = provider.apiKeyRef != null
          ? await ref.read(securityServiceProvider).readSecret(provider.apiKeyRef!)
          : null;

      String reply;
      if (provider.kind == 'local_http') {
        final base = (provider.baseUrl ?? '').replaceFirst(RegExp(r'/+$'), '');
        final res = await dio.post<dynamic>(
          '$base/api/chat',
          data: {
            'model': provider.modelName ?? 'llama3.2',
            'messages': [
              {'role': 'user', 'content': prompt}
            ],
            'stream': false,
          },
        );
        final map = res.data is String
            ? jsonDecode(res.data as String) as Map<String, dynamic>
            : res.data as Map<String, dynamic>;
        reply = ((map['message'] as Map<String, dynamic>?)?['content'] as String?) ??
            map.toString();
      } else if (provider.kind == 'cloud_gemini') {
        final base = (provider.baseUrl ?? '').replaceFirst(RegExp(r'/+$'), '');
        final model = provider.modelName ?? 'gemini-2.5-flash';
        final res = await dio.post<dynamic>(
          '$base/models/$model:generateContent',
          queryParameters: {'key': ?apiKey},
          data: {
            'contents': [
              {
                'parts': [
                  {'text': prompt}
                ]
              }
            ]
          },
        );
        final map = res.data as Map<String, dynamic>;
        final candidates = map['candidates'] as List<dynamic>? ?? const [];
        final first = candidates.firstOrNull as Map<String, dynamic>?;
        final parts =
            (first?['content'] as Map<String, dynamic>?)?['parts'] as List<dynamic>?;
        reply = (parts?.firstOrNull as Map<String, dynamic>?)?['text'] as String? ??
            'Empty response';
      } else {
        final base = (provider.baseUrl ?? '').replaceFirst(RegExp(r'/+$'), '');
        final res = await dio.post<dynamic>(
          '$base/chat/completions',
          options: Options(
            headers: {
              if (apiKey != null && apiKey.isNotEmpty)
                'Authorization': 'Bearer $apiKey',
            },
          ),
          data: {
            'model': provider.modelName ?? 'gpt-4o-mini',
            'messages': [
              {'role': 'user', 'content': prompt}
            ],
          },
        );
        final map = res.data as Map<String, dynamic>;
        final choices = map['choices'] as List<dynamic>? ?? const [];
        final msg = (choices.firstOrNull as Map<String, dynamic>?)?['message']
            as Map<String, dynamic>?;
        reply = (msg?['content'] as String?) ?? 'Empty response';
      }

      if (mounted) {
        setState(() => _messages.add(_ChatMessage(role: 'assistant', text: reply)));
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _messages.add(
            _ChatMessage(role: 'error', text: 'Provider error: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _fmtSize(int bytes) {
    final gb = bytes / (1024 * 1024 * 1024);
    if (gb >= 1.0) return '${gb.toStringAsFixed(2)} GB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final providersStream = db.select(db.aiProviders).watch();
    final modelsStream = db.select(db.localAiModels).watch();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Center'),
        actions: [
          IconButton(
            tooltip: 'Add AI Provider',
            onPressed: _addProviderDialog,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Chat'),
            Tab(text: 'Providers'),
            Tab(text: 'Local Models'),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabs,
          children: [
            // Chat tab
            StreamBuilder<List<AiProvider>>(
              stream: providersStream,
              builder: (context, snap) {
                final providers = snap.data ?? const <AiProvider>[];
                final active = providers
                        .where((p) => p.id == _selectedProviderId)
                        .firstOrNull ??
                    providers.firstOrNull;

                return ResponsivePageContainer(
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      if (providers.isNotEmpty)
                        DropdownButtonFormField<String>(
                          initialValue: active?.id,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Active AI Provider',
                          ),
                          items: [
                            for (final p in providers)
                              DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.name} (${p.kind})'),
                              ),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedProviderId = v),
                        ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: active == null
                            ? Center(
                                child: NexoraEmptyState(
                                  icon: Icons.auto_awesome_outlined,
                                  title: 'No AI Provider Configured',
                                  message:
                                      'NEXORA keeps its APK small by never bundling multi-GB AI models. '
                                      'Connect a local llama.cpp/Ollama server or configure an optional encrypted cloud API.',
                                  actionLabel: 'Add Provider',
                                  onAction: _addProviderDialog,
                                ),
                              )
                            : _messages.isEmpty
                                ? Center(
                                    child: Text(
                                      'Connected to ${active.name} (${active.modelName ?? ''}).\n'
                                      'Prompts are sent only when you press Send.',
                                      textAlign: TextAlign.center,
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: _messages.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (ctx, i) {
                                      final m = _messages[i];
                                      final isUser = m.role == 'user';
                                      return Align(
                                        alignment: isUser
                                            ? Alignment.centerRight
                                            : Alignment.centerLeft,
                                        child: Card(
                                          color: isUser
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withValues(alpha: 0.16)
                                              : null,
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: SelectableText(m.text),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                      if (active != null) ...[
                        if (_sending) const LinearProgressIndicator(minHeight: 2),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _promptCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'Ask local or configured AI...',
                                  ),
                                  onSubmitted: (_) => _sendPrompt(active),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed:
                                    _sending ? null : () => _sendPrompt(active),
                                child: const Icon(Icons.send_rounded),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),

            // Providers & external apps tab
            ResponsivePageContainer(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: NexoraTokens.spaceMd),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'External Local AI Apps',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'PocketPal AI: ${_pocketPalInstalled ? "Detected" : "Not detected"}\n'
                            'Layla AI: ${_laylaInstalled ? "Detected" : "Not detected"}\n\n'
                            'Note: Standalone mobile LLM apps that do not expose an HTTP/IPC API '
                            'are launched via external app/share integration rather than claimed as in-process execution.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<AiProvider>>(
                    stream: providersStream,
                    builder: (context, snap) {
                      final items = snap.data ?? const [];
                      if (items.isEmpty) {
                        return NexoraEmptyState(
                          icon: Icons.hub_outlined,
                          title: 'No Configured Endpoints',
                          message:
                              'Configure a local llama.cpp/Ollama endpoint or optional cloud provider.',
                          actionLabel: 'Add Provider',
                          onAction: _addProviderDialog,
                        );
                      }
                      return Card(
                        child: Column(
                          children: [
                            for (final p in items)
                              ListTile(
                                leading: const Icon(Icons.memory_rounded),
                                title: Text(p.name),
                                subtitle: Text('${p.kind} • ${p.baseUrl ?? ''}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    if (p.apiKeyRef != null) {
                                      await ref
                                          .read(securityServiceProvider)
                                          .deleteSecret(p.apiKeyRef!);
                                    }
                                    await (db.delete(db.aiProviders)
                                          ..where((t) => t.id.equals(p.id)))
                                        .go();
                                  },
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Local models inventory tab
            ResponsivePageContainer(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.add_box_outlined),
                      title: const Text('Register Local Model File'),
                      subtitle: const Text(
                        'Track .gguf / .onnx storage size & estimated RAM footprint',
                      ),
                      onTap: _importLocalModelMetadata,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: StreamBuilder<List<LocalAiModel>>(
                      stream: modelsStream,
                      builder: (context, snap) {
                        final list = snap.data ?? const [];
                        if (list.isEmpty) {
                          return const Center(
                            child: NexoraEmptyState(
                              icon: Icons.storage_outlined,
                              title: 'No Local Models Registered',
                              message:
                                  'Import GGUF or ONNX model references to monitor disk and estimated RAM usage.',
                            ),
                          );
                        }
                        return ListView.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (ctx, i) {
                            final m = list[i];
                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.model_training_outlined),
                                title: Text(m.name),
                                subtitle: Text(
                                  '${m.format} (${m.quantization}) • Disk: ${_fmtSize(m.sizeBytes)} • Est RAM: ${_fmtSize(m.estimatedRamBytes)}',
                                ),
                                trailing: IconButton(
                                  tooltip: 'Remove model reference',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => (db.delete(db.localAiModels)
                                        ..where((t) => t.id.equals(m.id)))
                                      .go(),
                                ),
                              ),
                            );
                          },
                        );
                      },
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
