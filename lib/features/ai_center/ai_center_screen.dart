import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/security/security_service.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../platform/android/android_platform_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'ai_chat_engine.dart';
import 'ai_presets.dart';
import 'gguf_parser.dart';
import 'native_module_installer.dart';
import 'nexora_llama_ffi.dart';

/// Offline-first AI Center with 3-step Cloud/Server/GGUF Setup Wizard,
/// native arm64 llama.cpp FFI streaming engine, GGUF header & RAM validator,
/// curated resumable downloads, Markdown + code-block chat, and file attachments.
class AiCenterScreen extends ConsumerStatefulWidget {
  const AiCenterScreen({super.key});

  @override
  ConsumerState<AiCenterScreen> createState() => _AiCenterScreenState();
}

class _AiCenterScreenState extends ConsumerState<AiCenterScreen>
    with SingleTickerProviderStateMixin {
  static const _ctxKey = 'ai_gguf_context_len';
  static const _threadsKey = 'ai_gguf_threads';

  late final AppDatabase _db;
  late final SecurityService _security;
  late final AndroidPlatformBridge _bridge;
  late final StoragePermissionService _storage;

  late final TabController _tabs;
  final TextEditingController _promptCtrl = TextEditingController();

  // Conversations & active thread
  List<AiConversation> _conversations = const [];
  AiConversation _activeConv = AiConversation(
    id: 'conv_${DateTime.now().millisecondsSinceEpoch}',
    title: 'New Chat',
    updatedAt: DateTime.now().toUtc(),
  );

  // Active target ('prov:<id>' or 'model:<id>')
  String? _selectedTargetKey;
  bool _streaming = false;
  String _streamingBuffer = '';
  CancelToken? _httpCancelToken;
  String? _attachedFileName;
  String? _attachedContextText;

  // Device RAM & local GGUF runtime config
  int _deviceTotalRamBytes = 0;
  int _deviceAvailRamBytes = 0;
  int _nCtx = 2048;
  int _nThreads = 4;
  String? _optionalLlamaPath;
  OptionalModulePack? _llamaPackMeta;
  bool _moduleBusy = false;
  double _moduleProgress = 0.0;
  String? _moduleStatus;
  bool _pocketPalInstalled = false;
  bool _laylaInstalled = false;

  // Curated download state
  String? _downloadingModelId;
  double _downloadProgress = 0;
  String _downloadStatus = '';
  CancelToken? _downloadCancelToken;

  // 3-step Wizard state
  int _wizardStep = 0;
  AiWizardCategory _wizCategory = AiWizardCategory.onDevice;
  AiCloudPreset _wizPreset = AiPresetsCatalog.cloudPresets.first;
  final TextEditingController _wizBaseUrlCtrl = TextEditingController(
    text: AiPresetsCatalog.cloudPresets.first.baseUrl,
  );
  final TextEditingController _wizApiKeyCtrl = TextEditingController();
  final TextEditingController _wizModelCtrl = TextEditingController(
    text: AiPresetsCatalog.cloudPresets.first.defaultModel,
  );
  List<String> _wizFetchedModels =
      AiPresetsCatalog.cloudPresets.first.fallbackModels;
  bool _wizFetchingModels = false;
  String? _wizSelectedGgufPath;
  GgufHeaderInfo? _wizGgufInfo;
  bool _wizTesting = false;
  String? _wizTestOutput;
  String? _wizTestError;

  @override
  void initState() {
    super.initState();
    _db = ref.read(appDatabaseProvider);
    _security = ref.read(securityServiceProvider);
    _bridge = ref.read(androidPlatformBridgeProvider);
    _storage = ref.read(storagePermissionServiceProvider);
    _tabs = TabController(length: 3, vsync: this);
    scheduleMicrotask(_initialize);
  }

  @override
  void dispose() {
    _httpCancelToken?.cancel();
    _downloadCancelToken?.cancel();
    _tabs.dispose();
    _promptCtrl.dispose();
    _wizBaseUrlCtrl.dispose();
    _wizApiKeyCtrl.dispose();
    _wizModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final convs = await AiChatEngine.loadConversations();
      final mem = await _bridge.getDeviceMemoryInfo();
      final optSo = await NexoraLlamaFfiEngine.findOptionalModulePath();
      final packMeta = await NativeModuleInstaller.loadBundledLlamaPack();
      final savedCtx = int.tryParse((await _db.getSetting(_ctxKey)) ?? '');
      final savedThr = int.tryParse((await _db.getSetting(_threadsKey)) ?? '');
      final pocket = await _bridge.isPackageInstalled('com.pocketpalai');
      final layla = await _bridge.isPackageInstalled('com.layla');
      if (!mounted) return;
      setState(() {
        if (convs.isNotEmpty) {
          _conversations = convs;
          _activeConv = convs.first;
          if (_activeConv.localModelId != null) {
            _selectedTargetKey = 'model:${_activeConv.localModelId}';
          } else if (_activeConv.providerId != null) {
            _selectedTargetKey = 'prov:${_activeConv.providerId}';
          }
        }
        _deviceTotalRamBytes = mem?.totalMemBytes ?? 0;
        _deviceAvailRamBytes = mem?.availMemBytes ?? 0;
        _optionalLlamaPath = optSo;
        _llamaPackMeta = packMeta;
        if (savedCtx != null) _nCtx = savedCtx;
        if (savedThr != null) _nThreads = savedThr;
        _pocketPalInstalled = pocket;
        _laylaInstalled = layla;
      });
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // In-app GGUF file discovery (no hunting through external Files app)
  // ---------------------------------------------------------------------------

  Future<void> _pickGgufInApp({required bool addImmediately}) async {
    final candidates = <File>[];
    try {
      final support = await getApplicationSupportDirectory();
      final docs = await getApplicationDocumentsDirectory();
      final stats = await _storage.getDeviceStorageStats();
      final searchDirs = <String>[
        p.join(support.path, 'ai_models'),
        docs.path,
        if (stats != null) stats.downloadsDir,
        if (stats != null) stats.documentsDir,
      ];
      for (final dPath in searchDirs) {
        final d = Directory(dPath);
        if (!d.existsSync()) continue;
        for (final ent in d.listSync(followLinks: false)) {
          if (ent is File && ent.path.toLowerCase().endsWith('.gguf')) {
            candidates.add(ent);
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    final pickedPath = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'In-App GGUF Model Picker',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Found ${candidates.length} .gguf file(s) in Downloads / Documents / NEXORA storage.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              if (candidates.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No local .gguf files detected automatically yet. Download one from the Models tab or browse manually.',
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: candidates.length,
                    itemBuilder: (_, idx) {
                      final f = candidates[idx];
                      return ListTile(
                        leading: const Icon(Icons.memory_rounded),
                        title: Text(p.basename(f.path)),
                        subtitle: Text(_fmtBytes(f.lengthSync())),
                        onTap: () => Navigator.pop(ctx, f.path),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await FilePicker.pickFile(
                    dialogTitle: 'Locate .gguf file',
                  );
                  if (ctx.mounted && picked?.path != null) {
                    Navigator.pop(ctx, picked!.path);
                  }
                },
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: const Text('Browse Other Location…'),
              ),
            ],
          ),
        ),
      ),
    );

    if (pickedPath == null || !mounted) return;
    await _validateAndSelectGguf(pickedPath, registerInDb: addImmediately);
  }

  Future<String?> _validateAndSelectGguf(
    String path, {
    required bool registerInDb,
  }) async {
    try {
      final info = await GgufParser.inspectFile(path);
      final ramBytes = info.estimateRamBytes(runtimeContext: _nCtx);
      if (registerInDb) {
        final id = 'gguf_${DateTime.now().millisecondsSinceEpoch}';
        await _db.into(_db.localAiModels).insert(
              LocalAiModelsCompanion.insert(
                id: id,
                name: info.modelName.isNotEmpty
                    ? info.modelName
                    : p.basenameWithoutExtension(path),
                filePath: path,
                format: 'GGUF_v${info.version}',
                sizeBytes: info.fileSizeBytes,
                estimatedRamBytes: ramBytes,
                quantization: Value(info.quantization),
                createdAt: DateTime.now().toUtc(),
              ),
            );
        if (mounted) {
          setState(() => _selectedTargetKey = 'model:$id');
        }
        return id;
      }
      if (mounted) {
        setState(() {
          _wizSelectedGgufPath = path;
          _wizGgufInfo = info;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid GGUF file: $e')),
        );
      }
    }
    return null;
  }

  Future<void> _fetchWizardModels() async {
    setState(() => _wizFetchingModels = true);
    final models = await AiChatEngine.fetchAvailableModels(
      kind: _wizPreset.kind,
      baseUrl: _wizBaseUrlCtrl.text.trim(),
      apiKey: _wizApiKeyCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _wizFetchingModels = false;
      if (models.isNotEmpty) {
        _wizFetchedModels = models;
        if (!models.contains(_wizModelCtrl.text.trim())) {
          _wizModelCtrl.text = models.first;
        }
      }
    });
  }

  Future<void> _runWizardTestSayHi() async {
    setState(() {
      _wizTesting = true;
      _wizTestOutput = null;
      _wizTestError = null;
    });

    try {
      if (_wizCategory == AiWizardCategory.onDevice) {
        final path = _wizSelectedGgufPath;
        final info = _wizGgufInfo;
        if (path == null || info == null) {
          throw StateError('Pick a valid .gguf file in Step 2 first.');
        }
        final buf = StringBuffer();
        await for (final tok in AiChatEngine.streamInference(
          kind: 'local_gguf',
          baseUrlOrPath: path,
          modelName: info.modelName,
          messages: const [(role: 'user', content: 'Say hi in 5 words.')],
          nCtx: _nCtx,
          nThreads: _nThreads,
          ggufTemplate: info.chatTemplateKind,
          optionalLlamaSoPath: _optionalLlamaPath,
        )) {
          buf.write(tok);
        }
        if (mounted) {
          setState(() {
            _wizTesting = false;
            _wizTestOutput = buf.toString().trim();
          });
        }
        return;
      }

      final buf = StringBuffer();
      await for (final tok in AiChatEngine.streamInference(
        kind: _wizPreset.kind,
        baseUrlOrPath: _wizBaseUrlCtrl.text.trim(),
        modelName: _wizModelCtrl.text.trim(),
        messages: const [(role: 'user', content: 'Say hi in one short line.')],
        apiKey: _wizApiKeyCtrl.text.trim(),
      )) {
        buf.write(tok);
      }
      if (mounted) {
        setState(() {
          _wizTesting = false;
          _wizTestOutput = buf.toString().trim();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _wizTesting = false;
          _wizTestError = e.toString();
        });
      }
    }
  }

  Future<void> _saveWizardSetup() async {
    if (_wizCategory == AiWizardCategory.onDevice) {
      final path = _wizSelectedGgufPath;
      if (path == null) return;
      final id = await _validateAndSelectGguf(path, registerInDb: true);
      if (id != null && mounted) {
        _tabs.animateTo(0);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('On-device GGUF model ready in Chat!')),
        );
      }
      return;
    }

    final url = _wizBaseUrlCtrl.text.trim();
    final model = _wizModelCtrl.text.trim();
    final key = _wizApiKeyCtrl.text.trim();
    if (url.isEmpty || model.isEmpty) return;

    final id = 'prov_${DateTime.now().millisecondsSinceEpoch}';
    String? apiKeyRef;
    if (key.isNotEmpty) {
      apiKeyRef = 'ai_key_$id';
      await _security.writeSecret(apiKeyRef, key);
    }

    await _db.into(_db.aiProviders).insert(
          AiProvidersCompanion.insert(
            id: id,
            name: '${_wizPreset.label} ($model)',
            kind: _wizPreset.kind,
            baseUrl: Value(url),
            modelName: Value(model),
            apiKeyRef: Value(apiKeyRef),
            requiresConsent: Value(_wizCategory == AiWizardCategory.cloud),
            createdAt: DateTime.now().toUtc(),
          ),
        );

    if (mounted) {
      setState(() {
        _selectedTargetKey = 'prov:$id';
        _wizardStep = 0;
      });
      _tabs.animateTo(0);
    }
  }

  // ---------------------------------------------------------------------------
  // Streaming Chat Execution, Attachments & Conversations
  // ---------------------------------------------------------------------------

  Future<void> _attachContextFile() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Attach .txt, .md, .csv, or .pdf for prompt context',
      type: FileType.custom,
      allowedExtensions: const ['txt', 'md', 'csv', 'json', 'pdf'],
    );
    if (picked?.path == null) return;
    final extracted = await AiChatEngine.extractAttachmentText(picked!.path!);
    if (!mounted) return;
    setState(() {
      _attachedFileName = picked.name;
      _attachedContextText = extracted;
    });
  }

  Future<void> _sendOrRegenerate({
    required List<AiProvider> providers,
    required List<LocalAiModel> localModels,
    bool regenerate = false,
  }) async {
    final targetKey = _selectedTargetKey ??
        (localModels.isNotEmpty
            ? 'model:${localModels.first.id}'
            : providers.isNotEmpty
                ? 'prov:${providers.first.id}'
                : null);
    if (targetKey == null) return;

    AiProvider? activeProv;
    LocalAiModel? activeModel;
    if (targetKey.startsWith('prov:')) {
      final pid = targetKey.substring(5);
      activeProv = providers.where((p) => p.id == pid).firstOrNull;
    } else if (targetKey.startsWith('model:')) {
      final mid = targetKey.substring(6);
      activeModel = localModels.where((m) => m.id == mid).firstOrNull;
    }
    if (activeProv == null && activeModel == null) return;

    var messagesList = List<AiChatMessage>.of(_activeConv.messages);
    if (regenerate) {
      while (messagesList.isNotEmpty &&
          (messagesList.last.role == 'assistant' ||
              messagesList.last.role == 'error')) {
        messagesList.removeLast();
      }
      if (messagesList.isEmpty) return;
    } else {
      final text = _promptCtrl.text.trim();
      if (text.isEmpty) return;

      if (activeProv != null && activeProv.requiresConsent) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Cloud AI Privacy Notice'),
            content: Text(
              'Send prompt${_attachedFileName != null ? " + attached file \"$_attachedFileName\"" : ""} to "${activeProv!.name}" over HTTPS? NEXORA never auto-uploads private files without sending.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Send'),
              ),
            ],
          ),
        );
        if (ok != true) return;
      }

      _promptCtrl.clear();
      messagesList.add(
        AiChatMessage(
          role: 'user',
          text: text,
          attachmentName: _attachedFileName,
          attachmentPreview: _attachedContextText,
          timestamp: DateTime.now().toUtc(),
        ),
      );
    }

    final firstUserTitle = messagesList
        .firstWhere((m) => m.role == 'user', orElse: () => messagesList.first)
        .text;
    final updatedTitle = _activeConv.messages.isEmpty
        ? (firstUserTitle.length > 32
            ? '${firstUserTitle.substring(0, 32)}…'
            : firstUserTitle)
        : _activeConv.title;

    setState(() {
      _activeConv = _activeConv.copyWith(
        title: updatedTitle,
        providerId: activeProv?.id,
        localModelId: activeModel?.id,
        messages: messagesList,
        updatedAt: DateTime.now().toUtc(),
      );
      _attachedFileName = null;
      _attachedContextText = null;
      _streaming = true;
      _streamingBuffer = '';
    });

    final cancelToken = CancelToken();
    _httpCancelToken = cancelToken;

    final apiMessages = messagesList
        .where((m) => m.role == 'user' || m.role == 'assistant')
        .map((m) {
          final att = (m.attachmentPreview != null &&
                  m.attachmentPreview!.isNotEmpty)
              ? '\n\n[Attached File: ${m.attachmentName}]\n${m.attachmentPreview}'
              : '';
          return (role: m.role, content: '${m.text}$att');
        })
        .toList(growable: false);

    try {
      Stream<String> stream;
      if (activeModel != null) {
        final info = await GgufParser.inspectFile(activeModel.filePath);
        stream = AiChatEngine.streamInference(
          kind: 'local_gguf',
          baseUrlOrPath: activeModel.filePath,
          modelName: activeModel.name,
          messages: apiMessages,
          systemPrompt: _activeConv.systemPrompt,
          nCtx: _nCtx,
          nThreads: _nThreads,
          ggufTemplate: info.chatTemplateKind,
          optionalLlamaSoPath: _optionalLlamaPath,
        );
      } else {
        final apiKey = activeProv!.apiKeyRef != null
            ? await _security.readSecret(activeProv.apiKeyRef!)
            : null;
        stream = AiChatEngine.streamInference(
          kind: activeProv.kind,
          baseUrlOrPath: activeProv.baseUrl ?? '',
          modelName: activeProv.modelName ?? '',
          messages: apiMessages,
          systemPrompt: _activeConv.systemPrompt,
          apiKey: apiKey,
          cancelToken: cancelToken,
        );
      }

      await for (final chunk in stream) {
        if (!mounted) break;
        setState(() => _streamingBuffer += chunk);
      }

      final replyText = _streamingBuffer.trim().isEmpty
          ? '(Stopped / Empty response)'
          : _streamingBuffer.trim();
      messagesList.add(
        AiChatMessage(
          role: 'assistant',
          text: replyText,
          timestamp: DateTime.now().toUtc(),
        ),
      );
    } catch (e) {
      if (_streamingBuffer.trim().isNotEmpty) {
        messagesList.add(
          AiChatMessage(
            role: 'assistant',
            text: _streamingBuffer.trim(),
            timestamp: DateTime.now().toUtc(),
          ),
        );
      } else if (!cancelToken.isCancelled) {
        messagesList.add(
          AiChatMessage(
            role: 'error',
            text: 'Inference failed: $e',
            timestamp: DateTime.now().toUtc(),
          ),
        );
      }
    }

    final savedConv = _activeConv.copyWith(
      messages: messagesList,
      updatedAt: DateTime.now().toUtc(),
    );
    await AiChatEngine.saveConversation(savedConv);
    final refreshed = await AiChatEngine.loadConversations();
    if (!mounted) return;
    setState(() {
      _activeConv = savedConv;
      _conversations = refreshed;
      _streaming = false;
      _streamingBuffer = '';
      _httpCancelToken = null;
    });
  }

  void _stopGeneration() {
    _httpCancelToken?.cancel('Stopped by user');
    NexoraLlamaFfiEngine.requestStop();
  }

  Future<void> _downloadCuratedModel(CuratedGgufModel model) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Download ${model.name}?'),
        content: Text(
          'Download size: ${model.sizeLabel} (${model.quantization})\n'
          'Estimated RAM: ${_fmtBytes(model.estimatedRamBytes)}\n'
          'License: ${model.license}\n\n'
          '${model.notes}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Download'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final token = CancelToken();
    _downloadCancelToken = token;
    setState(() {
      _downloadingModelId = model.id;
      _downloadProgress = 0;
      _downloadStatus = 'Starting download…';
    });

    try {
      final res = await AiChatEngine.downloadResumableGguf(
        url: model.downloadUrl,
        fileName: '${model.id}.gguf',
        expectedSha256Prefix: model.sha256Prefix,
        cancelToken: token,
        onProgress: (rec, tot) {
          if (!mounted) return;
          setState(() {
            _downloadProgress = tot > 0 ? (rec / tot).clamp(0.0, 1.0) : 0;
            _downloadStatus = tot > 0
                ? '${_fmtBytes(rec)} / ${_fmtBytes(tot)}'
                : _fmtBytes(rec);
          });
        },
      );
      await _validateAndSelectGguf(res.path, registerInDb: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${model.name} downloaded & verified!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download paused/failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloadingModelId = null;
          _downloadCancelToken = null;
        });
      }
    }
  }

  Future<void> _openConversationsAndPromptSheet() async {
    final sysCtrl = TextEditingController(text: _activeConv.systemPrompt);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Conversations',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    setState(() {
                      _activeConv = AiConversation(
                        id: 'conv_${DateTime.now().millisecondsSinceEpoch}',
                        title: 'New Chat',
                        updatedAt: DateTime.now().toUtc(),
                      );
                    });
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const Text('New Chat'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: sysCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'System Prompt for active chat',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Save system prompt',
                  icon: const Icon(Icons.check_rounded),
                  onPressed: () async {
                    final next = _activeConv.copyWith(
                      systemPrompt: sysCtrl.text.trim(),
                    );
                    await AiChatEngine.saveConversation(next);
                    if (mounted) setState(() => _activeConv = next);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
            ),
            const Divider(height: 18),
            Expanded(
              child: _conversations.isEmpty
                  ? const Center(child: Text('No saved conversations yet.'))
                  : ListView.builder(
                      itemCount: _conversations.length,
                      itemBuilder: (_, idx) {
                        final c = _conversations[idx];
                        return ListTile(
                          leading: const Icon(Icons.chat_bubble_outline),
                          title: Text(
                            c.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${c.messages.length} messages'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await AiChatEngine.deleteConversation(c.id);
                              final list = await AiChatEngine.loadConversations();
                              if (mounted) setState(() => _conversations = list);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                          onTap: () {
                            setState(() => _activeConv = c);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
    sysCtrl.dispose();
  }

  String _fmtBytes(int bytes) {
    final gb = bytes / (1024 * 1024 * 1024);
    if (gb >= 1.0) return '${gb.toStringAsFixed(2)} GB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final providersStream = _db.select(_db.aiProviders).watch();
    final modelsStream = _db.select(_db.localAiModels).watch();

    return NexoraScaffold(
      moduleId: 'ai_center',
      title: 'AI Center',
      subtitle: 'Local GGUF, private server & cloud',
      actions: [
        IconButton(
          tooltip: 'Conversations & System Prompt',
          onPressed: _openConversationsAndPromptSheet,
          icon: const Icon(Icons.forum_outlined),
        ),
        IconButton(
          tooltip: '3-Step Setup Wizard',
          onPressed: () => _tabs.animateTo(1),
          icon: const Icon(Icons.auto_fix_high_outlined),
        ),
      ],
      bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Chat'),
              ),
            ),
            Tab(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Setup Wizard'),
              ),
            ),
            Tab(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Models'),
              ),
            ),
          ],
        ),
      body: SafeArea(
        child: StreamBuilder<List<AiProvider>>(
          stream: providersStream,
          builder: (context, provSnap) => StreamBuilder<List<LocalAiModel>>(
            stream: modelsStream,
            builder: (context, modSnap) {
              final providers = provSnap.data ?? const <AiProvider>[];
              final models = modSnap.data ?? const <LocalAiModel>[];
              return TabBarView(
                controller: _tabs,
                children: [
                  _buildChatTab(providers, models),
                  _buildWizardTab(),
                  _buildModelsTab(providers, models),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildChatTab(
    List<AiProvider> providers,
    List<LocalAiModel> localModels,
  ) {
    final items = <DropdownMenuItem<String>>[
      for (final m in localModels)
        DropdownMenuItem(
          value: 'model:${m.id}',
          child: Text('GGUF: ${m.name} (${m.quantization})'),
        ),
      for (final prov in providers)
        DropdownMenuItem(
          value: 'prov:${prov.id}',
          child: Text('${prov.name} • ${prov.kind}'),
        ),
    ];
    final validKey = items.any((e) => e.value == _selectedTargetKey)
        ? _selectedTargetKey
        : items.firstOrNull?.value;

    final cs = Theme.of(context).colorScheme;
    final hasLastAssistant = _activeConv.messages
        .any((m) => m.role == 'assistant' || m.role == 'error');

    return ResponsivePageContainer(
      child: Column(
        children: [
          const SizedBox(height: 8),
          if (items.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: validKey,
              isExpanded: true,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Active AI Model / Provider',
                border: OutlineInputBorder(),
              ),
              items: items,
              onChanged: (v) => setState(() => _selectedTargetKey = v),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: NexoraEmptyState(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Configure AI in 3 Steps',
                      message:
                          'Run an on-device GGUF model offline, connect your Ollama/LM Studio server, or paste an API key for OpenAI, Gemini, Claude, Groq, or DeepSeek.',
                      actionLabel: 'Open Setup Wizard',
                      onAction: () => _tabs.animateTo(1),
                    ),
                  )
                : (_activeConv.messages.isEmpty && !_streaming)
                    ? Center(
                        child: Text(
                          'Thread: ${_activeConv.title}\nTap Conversations to set a System Prompt or attach a TXT/PDF document below.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount:
                            _activeConv.messages.length + (_streaming ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          if (_streaming && idx == _activeConv.messages.length) {
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const LinearProgressIndicator(minHeight: 2),
                                    const SizedBox(height: 8),
                                    _AiMarkdownView(
                                      text: _streamingBuffer.isEmpty
                                          ? 'Thinking…'
                                          : _streamingBuffer,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          final msg = _activeConv.messages[idx];
                          final isUser = msg.role == 'user';
                          final isErr = msg.role == 'error';
                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Card(
                              color: isErr
                                  ? cs.errorContainer
                                  : isUser
                                      ? cs.primaryContainer
                                      : null,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (msg.attachmentName != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: Chip(
                                          avatar: const Icon(
                                            Icons.attach_file,
                                            size: 14,
                                          ),
                                          label: Text(msg.attachmentName!),
                                        ),
                                      ),
                                    if (isUser || isErr)
                                      SelectableText(msg.text)
                                    else
                                      _AiMarkdownView(text: msg.text),
                                    if (!isUser)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: 'Copy response',
                                            iconSize: 16,
                                            onPressed: () => Clipboard.setData(
                                              ClipboardData(text: msg.text),
                                            ),
                                            icon:
                                                const Icon(Icons.copy_rounded),
                                          ),
                                          if (idx ==
                                                  _activeConv.messages.length -
                                                      1 &&
                                              hasLastAssistant &&
                                              !_streaming)
                                            IconButton(
                                              tooltip: 'Regenerate',
                                              iconSize: 16,
                                              onPressed: () =>
                                                  _sendOrRegenerate(
                                                providers: providers,
                                                localModels: localModels,
                                                regenerate: true,
                                              ),
                                              icon: const Icon(
                                                Icons.refresh_rounded,
                                              ),
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_attachedFileName != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: const Icon(Icons.description_outlined, size: 16),
                label: Text(_attachedFileName!),
                onDeleted: () => setState(() {
                  _attachedFileName = null;
                  _attachedContextText = null;
                }),
              ),
            ),
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Attach TXT / MD / PDF',
                    onPressed: _streaming ? null : _attachContextFile,
                    icon: const Icon(Icons.attach_file_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _promptCtrl,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Ask local or cloud AI…',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) {
                        if (!_streaming) {
                          _sendOrRegenerate(
                            providers: providers,
                            localModels: localModels,
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  _streaming
                      ? FilledButton.tonal(
                          onPressed: _stopGeneration,
                          child: const Icon(Icons.stop_rounded),
                        )
                      : FilledButton(
                          onPressed: () => _sendOrRegenerate(
                            providers: providers,
                            localModels: localModels,
                          ),
                          child: const Icon(Icons.send_rounded),
                        ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWizardTab() {
    final cs = Theme.of(context).colorScheme;
    final nativeReady = NexoraLlamaFfiEngine.isNativeAvailable(
      optionalModulePath: _optionalLlamaPath,
    );
    final info = _wizGgufInfo;
    final ramWarn = (info != null &&
        _deviceTotalRamBytes > 0 &&
        info.estimateRamBytes(runtimeContext: _nCtx) >
            _deviceTotalRamBytes * 0.78);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Stepper(
            physics: const NeverScrollableScrollPhysics(),
            currentStep: _wizardStep,
            onStepTapped: (i) => setState(() => _wizardStep = i),
            controlsBuilder: (ctx, details) => Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                children: [
                  if (_wizardStep < 2)
                    FilledButton(
                      onPressed: () => setState(() => _wizardStep++),
                      child: const Text('Next'),
                    ),
                  if (_wizardStep == 2)
                    FilledButton(
                      onPressed: _saveWizardSetup,
                      child: const Text('Save & Finish'),
                    ),
                  if (_wizardStep > 0)
                    TextButton(
                      onPressed: () => setState(() => _wizardStep--),
                      child: const Text('Back'),
                    ),
                ],
              ),
            ),
            steps: [
              Step(
                title: const Text('1. Choose Mode'),
                isActive: _wizardStep == 0,
                content: Column(
                  children: [
                    for (final cat in AiWizardCategory.values)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          _wizCategory == cat
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: _wizCategory == cat
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(cat.label),
                        subtitle: Text(cat.subtitle),
                        onTap: () {
                          setState(() {
                            _wizCategory = cat;
                            if (cat == AiWizardCategory.cloud) {
                              _wizPreset = AiPresetsCatalog.cloudPresets.first;
                            } else if (cat == AiWizardCategory.myServer) {
                              _wizPreset = AiPresetsCatalog.serverPresets.first;
                            }
                            _wizBaseUrlCtrl.text = _wizPreset.baseUrl;
                            _wizModelCtrl.text = _wizPreset.defaultModel;
                            _wizFetchedModels = _wizPreset.fallbackModels;
                          });
                        },
                      ),
                  ],
                ),
              ),
              Step(
                title: const Text('2. Pick Preset or GGUF'),
                isActive: _wizardStep == 1,
                content: _wizCategory == AiWizardCategory.onDevice
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nativeReady
                                ? 'On-device arm64 llama.cpp engine loaded cleanly.'
                                : 'On Android arm64 builds, libnexora_llama.so loads locally. Current host platform uses desktop fallback unless .so is present.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _pickGgufInApp(addImmediately: false),
                            icon: const Icon(Icons.folder_open_rounded, size: 18),
                            label: Text(
                              _wizSelectedGgufPath == null
                                  ? 'Pick .gguf File In-App'
                                  : p.basename(_wizSelectedGgufPath!),
                            ),
                          ),
                          if (info != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Arch: ${info.architecture} • Quant: ${info.quantization} • Template: ${info.chatTemplateKind.label}',
                            ),
                            Text(
                              'Disk: ${_fmtBytes(info.fileSizeBytes)} • Est RAM: ${_fmtBytes(info.estimateRamBytes(runtimeContext: _nCtx))}'
                              '${_deviceAvailRamBytes > 0 ? " (Free RAM: ${_fmtBytes(_deviceAvailRamBytes)})" : ""}',
                            ),
                            if (ramWarn)
                              Text(
                                'WARNING: Estimated RAM exceeds safe available device memory — model may crash (OOM) or run very slowly.',
                                style: TextStyle(color: cs.error),
                              ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final ctxVal in [1024, 2048, 4096])
                                ChoiceChip(
                                  label: Text('Ctx $ctxVal'),
                                  selected: _nCtx == ctxVal,
                                  onSelected: (_) async {
                                    setState(() => _nCtx = ctxVal);
                                    await _db.setSetting(_ctxKey, '$ctxVal');
                                  },
                                ),
                              for (final th in [2, 4, 6])
                                ChoiceChip(
                                  label: Text('$th Threads'),
                                  selected: _nThreads == th,
                                  onSelected: (_) async {
                                    setState(() => _nThreads = th);
                                    await _db.setSetting(_threadsKey, '$th');
                                  },
                                ),
                            ],
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final preset
                                  in (_wizCategory == AiWizardCategory.cloud
                                      ? AiPresetsCatalog.cloudPresets
                                      : AiPresetsCatalog.serverPresets))
                                ChoiceChip(
                                  label: Text(preset.label),
                                  selected: _wizPreset.id == preset.id,
                                  onSelected: (_) => setState(() {
                                    _wizPreset = preset;
                                    _wizBaseUrlCtrl.text = preset.baseUrl;
                                    _wizModelCtrl.text = preset.defaultModel;
                                    _wizFetchedModels = preset.fallbackModels;
                                  }),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_wizPreset.id == 'custom_openai' ||
                              _wizCategory == AiWizardCategory.myServer)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextField(
                                controller: _wizBaseUrlCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Base URL',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          if (_wizPreset.requiresKey)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextField(
                                controller: _wizApiKeyCtrl,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  labelText: 'API Key (stored in Android Keystore)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _wizModelCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Model',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonal(
                                onPressed:
                                    _wizFetchingModels ? null : _fetchWizardModels,
                                child: Text(
                                  _wizFetchingModels ? '…' : 'Fetch',
                                ),
                              ),
                            ],
                          ),
                          if (_wizFetchedModels.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              children: [
                                for (final m in _wizFetchedModels.take(6))
                                  ActionChip(
                                    label: Text(m),
                                    onPressed: () =>
                                        setState(() => _wizModelCtrl.text = m),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
              ),
              Step(
                title: const Text('3. Test ("Say hi")'),
                isActive: _wizardStep == 2,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _wizTesting ? null : _runWizardTestSayHi,
                      icon: const Icon(Icons.bolt_rounded, size: 18),
                      label: Text(_wizTesting ? 'Testing…' : 'Say hi'),
                    ),
                    if (_wizTestOutput != null) ...[
                      const SizedBox(height: 8),
                      Text('Response: $_wizTestOutput'),
                    ],
                    if (_wizTestError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _wizTestError!,
                        style: TextStyle(color: cs.error),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _downloadOptionalLlamaModule() async {
    final pack = _llamaPackMeta;
    if (pack == null) return;
    setState(() {
      _moduleBusy = true;
      _moduleProgress = 0;
      _moduleStatus = 'Downloading ${pack.name}...';
    });
    try {
      final installer = NativeModuleInstaller();
      final installed = await installer.downloadAndInstall(
        pack,
        onProgress: (r, t) {
          if (mounted && t > 0) setState(() => _moduleProgress = r / t);
        },
      );
      if (!mounted) return;
      setState(() {
        _optionalLlamaPath = installed.path;
        _moduleBusy = false;
        _moduleStatus = 'Verified SHA-256 & installed ${pack.id}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _moduleBusy = false;
        _moduleStatus = 'Module download failed: $e';
      });
    }
  }

  Future<void> _importLocalLlamaSo() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select libnexora_llama.so module',
    );
    final pickedPath = picked?.path;
    if (pickedPath == null) return;
    setState(() {
      _moduleBusy = true;
      _moduleStatus = 'Verifying native module...';
    });
    try {
      final installed = await NativeModuleInstaller().installLocalFile(
        pickedPath,
        expectedSha256: _llamaPackMeta?.sha256,
      );
      if (!mounted) return;
      setState(() {
        _optionalLlamaPath = installed.path;
        _moduleBusy = false;
        _moduleStatus =
            'Verified SHA-256 & loaded ${p.basename(pickedPath)}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _moduleBusy = false;
        _moduleStatus = 'Module import rejected: $e';
      });
    }
  }

  Future<void> _removeOptionalLlamaModule() async {
    await NativeModuleInstaller().uninstall();
    if (!mounted) return;
    setState(() {
      _optionalLlamaPath = null;
      _moduleStatus = 'Removed optional GGUF engine to free 6.6 MiB.';
    });
  }

  Widget _buildModelsTab(
    List<AiProvider> providers,
    List<LocalAiModel> localModels,
  ) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'On-Device & External Engines',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Offline GGUF runtime (`libnexora_llama.so` ~6.61 MiB) is delivered as a separate SHA-256 verified module pack so the core APK stays lean.\n'
                  'Status: ${_optionalLlamaPath != null ? "Installed at native_modules/arm64-v8a" : "Not installed (cloud/server AI works without download)"}.\n'
                  'PocketPal AI: ${_pocketPalInstalled ? "Detected" : "Not detected"} • '
                  'Layla AI: ${_laylaInstalled ? "Detected" : "Not detected"}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_moduleBusy) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _moduleProgress > 0 ? _moduleProgress : null),
                ],
                if (_moduleStatus != null) ...[
                  const SizedBox(height: 6),
                  Text(_moduleStatus!, style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _pickGgufInApp(addImmediately: true),
                      icon: const Icon(Icons.add_box_outlined, size: 18),
                      label: const Text('Import Local .gguf File'),
                    ),
                    if (_optionalLlamaPath == null) ...[
                      FilledButton.icon(
                        onPressed: _moduleBusy || _llamaPackMeta == null
                            ? null
                            : _downloadOptionalLlamaModule,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Download GGUF Pack (6.6 MiB)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _moduleBusy ? null : _importLocalLlamaSo,
                        icon: const Icon(Icons.extension_outlined, size: 18),
                        label: const Text('Import .so Pack'),
                      ),
                    ] else
                      OutlinedButton.icon(
                        onPressed: _moduleBusy ? null : _removeOptionalLlamaModule,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Remove GGUF Engine'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (localModels.isNotEmpty) ...[
          const NexoraSectionHeader(title: 'Installed / Registered Models'),
          const SizedBox(height: 6),
          for (final m in localModels)
            Card(
              child: ListTile(
                leading: const Icon(Icons.model_training_outlined),
                title: Text(m.name),
                subtitle: Text(
                  '${m.quantization} • Disk: ${_fmtBytes(m.sizeBytes)} • Est RAM: ${_fmtBytes(m.estimatedRamBytes)}',
                ),
                trailing: IconButton(
                  tooltip: 'Remove model & delete file if downloaded',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (m.filePath.contains('ai_models') &&
                        File(m.filePath).existsSync()) {
                      await File(m.filePath).delete();
                    }
                    await (_db.delete(_db.localAiModels)
                          ..where((t) => t.id.equals(m.id)))
                        .go();
                  },
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
        if (providers.isNotEmpty) ...[
          const NexoraSectionHeader(title: 'Configured Cloud & Server Endpoints'),
          const SizedBox(height: 6),
          for (final p in providers)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_done_outlined),
                title: Text(p.name),
                subtitle: Text('${p.kind} • ${p.baseUrl ?? ""}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (p.apiKeyRef != null) {
                      await _security.deleteSecret(p.apiKeyRef!);
                    }
                    await (_db.delete(_db.aiProviders)
                          ..where((t) => t.id.equals(p.id)))
                        .go();
                  },
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
        const NexoraSectionHeader(title: 'Curated Small Models (Resumable Download)'),
        const SizedBox(height: 6),
        for (final model in AiPresetsCatalog.curatedModels)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${model.name} (${model.quantization})',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Chip(label: Text(model.sizeLabel)),
                    ],
                  ),
                  Text(
                    'Est RAM: ${_fmtBytes(model.estimatedRamBytes)} • ${model.license}\n${model.notes}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  if (_downloadingModelId == model.id) ...[
                    LinearProgressIndicator(value: _downloadProgress),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_downloadStatus),
                        TextButton(
                          onPressed: () =>
                              _downloadCancelToken?.cancel('Paused'),
                          child: const Text('Pause'),
                        ),
                      ],
                    ),
                  ] else
                    FilledButton.tonalIcon(
                      onPressed: _downloadingModelId != null
                          ? null
                          : () => _downloadCuratedModel(model),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Download GGUF'),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AiMarkdownView extends StatelessWidget {
  const _AiMarkdownView({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final segments = <_MdSegment>[];
    final codeBlockRe = RegExp(r'```(\w*)\n([\s\S]*?)```');
    var cursor = 0;

    for (final m in codeBlockRe.allMatches(text)) {
      if (m.start > cursor) {
        segments.add(_MdSegment(false, '', text.substring(cursor, m.start)));
      }
      segments.add(_MdSegment(true, m.group(1) ?? '', m.group(2) ?? ''));
      cursor = m.end;
    }
    if (cursor < text.length) {
      segments.add(_MdSegment(false, '', text.substring(cursor)));
    }
    if (segments.isEmpty) {
      segments.add(_MdSegment(false, '', text));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final seg in segments)
          if (seg.isCode)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          seg.lang.isEmpty ? 'code' : seg.lang,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        IconButton(
                          tooltip: 'Copy code block',
                          iconSize: 16,
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: seg.content));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Code copied')),
                            );
                          },
                          icon: const Icon(Icons.content_copy_rounded),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(10),
                    child: SelectableText(
                      seg.content.trimRight(),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (seg.content.trim().isNotEmpty)
            SelectableText(seg.content.trim()),
      ],
    );
  }
}

class _MdSegment {
  const _MdSegment(this.isCode, this.lang, this.content);
  final bool isCode;
  final String lang;
  final String content;
}
