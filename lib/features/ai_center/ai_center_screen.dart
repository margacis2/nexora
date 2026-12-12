import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/security/security_service.dart';
import '../../platform/android/android_platform_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'ai_chat_engine.dart';
import 'ai_connections_tab.dart';
import 'ai_media_tabs.dart';
import 'ai_models_catalog.dart';
import 'ai_presets.dart';
import 'gguf_parser.dart';
import 'native_module_installer.dart';
import 'nexora_llama_ffi.dart';
import 'pdf_rag_engine.dart';

class AiCenterScreen extends ConsumerStatefulWidget {
  const AiCenterScreen({super.key});

  @override
  ConsumerState<AiCenterScreen> createState() => _AiCenterScreenState();
}

class _AiCenterScreenState extends ConsumerState<AiCenterScreen>
    with SingleTickerProviderStateMixin {
  static const _ctxKey = 'ai_gguf_context_len';
  static const _threadsKey = 'ai_gguf_threads';
  static const _tempKey = 'ai_gguf_temp';
  static const _targetKeyPref = 'ai_active_target_key';

  late final AppDatabase _db;
  late final SecurityService _security;
  late final AndroidPlatformBridge _bridge;

  late final TabController _tabs;
  final TextEditingController _promptCtrl = TextEditingController();
  final TextEditingController _modelSearchCtrl = TextEditingController();

  List<AiConversation> _conversations = const [];
  AiConversation _activeConv = AiConversation(
    id: 'conv_${DateTime.now().millisecondsSinceEpoch}',
    title: 'New Chat',
    updatedAt: DateTime.now().toUtc(),
  );

  // Provider mode: 'on_device' | 'my_server' | 'cloud'
  String _providerMode = 'on_device';
  String? _selectedTargetKey;
  bool _streaming = false;
  String _streamingBuffer = '';
  int _streamTokenCount = 0;
  DateTime? _streamStartedAt;
  String _lastGenStats = '';
  CancelToken? _httpCancelToken;

  // Document RAG state
  List<IndexedRagDocument> _ragDocs = const [];
  final Set<String> _activeRagDocIds = <String>{};
  bool _documentOnlyMode = true;
  bool _indexingDoc = false;

  // Device & native runtime state
  int _deviceTotalRamBytes = 0;
  int _deviceAvailRamBytes = 0;
  int _nCtx = 2048;
  int _nThreads = 4;
  double _temperature = 0.7;
  String? _optionalLlamaPath;
  bool _moduleBusy = false;

  // Model Library filters & downloads
  String _modelCategory = 'all';
  String? _downloadingModelId;
  double _downloadProgress = 0;
  String _downloadStatus = '';
  CancelToken? _downloadCancelToken;
  bool _importingModel = false;
  double _importProgress = 0;
  bool _importCancelled = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _db = ref.read(appDatabaseProvider);
    _security = ref.read(securityServiceProvider);
    _bridge = ref.read(androidPlatformBridgeProvider);
    _bootstrap();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _promptCtrl.dispose();
    _modelSearchCtrl.dispose();
    _httpCancelToken?.cancel();
    _downloadCancelToken?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final convs = await AiChatEngine.loadConversations();
    final ragDocs = await PdfRagEngine.loadDocuments();
    final ram = await _bridge.getDeviceMemoryInfo();
    final optPath = await NexoraLlamaFfiEngine.findOptionalModulePath();
    final savedCtx = int.tryParse((await _db.getSetting(_ctxKey)) ?? '');
    final savedThreads =
        int.tryParse((await _db.getSetting(_threadsKey)) ?? '');
    final savedTemp =
        double.tryParse((await _db.getSetting(_tempKey)) ?? '');
    final savedTarget = await _db.getSetting(_targetKeyPref);

    if (!mounted) return;
    setState(() {
      _conversations = convs;
      if (convs.isNotEmpty) _activeConv = convs.first;
      _ragDocs = ragDocs;
      _deviceTotalRamBytes = ram?.totalMemBytes ?? 0;
      _deviceAvailRamBytes = ram?.availMemBytes ?? 0;
      _optionalLlamaPath = optPath;
      if (savedCtx != null && savedCtx >= 512) _nCtx = savedCtx;
      if (savedThreads != null && savedThreads >= 1) _nThreads = savedThreads;
      if (savedTemp != null) _temperature = savedTemp;
      if (savedTarget != null && savedTarget.isNotEmpty) {
        _selectedTargetKey = savedTarget;
        if (savedTarget.startsWith('prov:')) {
          _providerMode = 'my_server';
        }
      }
    });
  }

  Future<void> _saveRuntimePrefs(
    int nCtx,
    int nThreads,
    double temperature,
  ) async {
    setState(() {
      _nCtx = nCtx;
      _nThreads = nThreads;
      _temperature = temperature;
    });
    await _db.setSetting(_ctxKey, nCtx.toString());
    await _db.setSetting(_threadsKey, nThreads.toString());
    await _db.setSetting(_tempKey, temperature.toStringAsFixed(2));
  }

  Future<void> _repairNativeModule() async {
    if (_moduleBusy) return;
    final pack = await NativeModuleInstaller.loadBundledLlamaPack();
    if (pack == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No native module pack entry found.')),
        );
      }
      return;
    }
    setState(() => _moduleBusy = true);
    try {
      final installer = NativeModuleInstaller();
      final f = await installer.downloadAndInstall(pack);
      if (!mounted) return;
      setState(() {
        _optionalLlamaPath = f.path;
        _moduleBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Verified and installed at ${f.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _moduleBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }

  Future<void> _attachRagDocument() async {
    final res = await FilePicker.pickFile(
      dialogTitle: 'Attach PDF, TXT, MD, CSV, or JSON',
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'txt', 'md', 'csv', 'json'],
    );
    final path = res?.path;
    if (path == null) return;
    setState(() => _indexingDoc = true);
    try {
      final doc = await PdfRagEngine.indexFile(path);
      final docs = await PdfRagEngine.loadDocuments();
      if (!mounted) return;
      setState(() {
        _ragDocs = docs;
        _activeRagDocIds.add(doc.id);
        _indexingDoc = false;
      });
      if (doc.isScannedLikely) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${doc.name} appears to be a scanned/image-only PDF (${doc.pageCount} pages). Text extraction found little text.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _indexingDoc = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to index document: $e')),
      );
    }
  }

  Future<void> _sendMessage(
    List<AiProvider> providers,
    List<LocalAiModel> localModels,
  ) async {
    final userText = _promptCtrl.text.trim();
    if (userText.isEmpty || _streaming) return;

    final target = _resolveTarget(providers, localModels);
    if (target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select or configure a model/server in Models or Connections first.',
          ),
        ),
      );
      return;
    }

    // Cloud document consent gate
    final selectedDocs = _ragDocs
        .where((d) => _activeRagDocIds.contains(d.id))
        .toList(growable: false);
    if (target.kind.startsWith('cloud_') && selectedDocs.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Send Document Excerpts to Cloud?'),
          content: Text(
            'You are using Cloud API (${target.label}). Relevant excerpts from ${selectedDocs.length} attached document(s) will be sent to ${target.baseUrlOrPath}.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send to Cloud'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    // Local compatibility check before running GGUF
    if (target.kind == 'local_gguf' && target.localModel != null) {
      final lm = target.localModel!;
      final diag = NexoraLlamaFfiEngine.diagnose(
        optionalModulePath: _optionalLlamaPath,
      );
      final report = AiModelsCatalogHelper.evaluateCompatibility(
        format: lm.format,
        modelSizeBytes: lm.sizeBytes,
        estimatedRamBytes: lm.estimatedRamBytes,
        contextLength: _nCtx,
        isArm64Android: Platform.isAndroid && diag.abi.contains('arm64'),
        nativeLlamaAvailable: diag.isAvailable,
        deviceTotalRamBytes: _deviceTotalRamBytes,
        deviceAvailRamBytes: _deviceAvailRamBytes,
        availableStorageBytes: null,
        notesOrFileName: lm.filePath,
      );
      if (report.level == ModelCompatibilityLevel.unsupported) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Model Incompatible'),
            content: Text(
              '${report.reasons.join('\n')}\n\n${report.recommendedAction}',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return;
      }
      if (report.level == ModelCompatibilityLevel.experimental) {
        if (!mounted) return;
        final cont = await _showExperimentalWarningDialog(report);
        if (!cont) return;
      }
    }

    // Build RAG-grounded prompt if documents are attached
    var finalUserPrompt = userText;
    String? attachmentLabel;
    if (selectedDocs.isNotEmpty) {
      final hits = PdfRagEngine.retrieveTopChunks(
        documents: selectedDocs,
        query: userText,
        topK: 4,
      );
      finalUserPrompt = PdfRagEngine.buildGroundedPrompt(
        userQuestion: userText,
        hits: hits,
        documentOnlyMode: _documentOnlyMode,
      );
      attachmentLabel = selectedDocs.map((d) => d.name).join(', ');
    }

    final userMsg = AiChatMessage(
      role: 'user',
      text: userText,
      attachmentName: attachmentLabel,
      timestamp: DateTime.now().toUtc(),
    );

    final updatedTitle = _activeConv.messages.isEmpty
        ? (userText.length > 36 ? '${userText.substring(0, 36)}...' : userText)
        : _activeConv.title;
    final convWithUser = _activeConv.copyWith(
      title: updatedTitle,
      messages: [..._activeConv.messages, userMsg],
      updatedAt: DateTime.now().toUtc(),
    );

    _promptCtrl.clear();
    _httpCancelToken = CancelToken();
    setState(() {
      _activeConv = convWithUser;
      _streaming = true;
      _streamingBuffer = '';
      _streamTokenCount = 0;
      _streamStartedAt = DateTime.now();
      _lastGenStats = '';
    });

    final apiMessages = <({String role, String content})>[
      for (var i = 0; i < convWithUser.messages.length; i++)
        if (convWithUser.messages[i].role != 'error')
          (
            role: convWithUser.messages[i].role,
            content: i == convWithUser.messages.length - 1
                ? finalUserPrompt
                : convWithUser.messages[i].text,
          ),
    ];

    try {
      var template = ChatTemplateKind.chatMl;
      if (target.kind == 'local_gguf') {
        try {
          final info = await GgufParser.inspectFile(target.baseUrlOrPath);
          template = info.chatTemplateKind;
        } catch (_) {}
      }

      final stream = AiChatEngine.streamInference(
        kind: target.kind,
        baseUrlOrPath: target.baseUrlOrPath,
        modelName: target.modelName,
        messages: apiMessages,
        systemPrompt: _activeConv.systemPrompt,
        apiKey: target.apiKey,
        nCtx: _nCtx,
        nThreads: _nThreads,
        ggufTemplate: template,
        optionalLlamaSoPath: _optionalLlamaPath,
        cancelToken: _httpCancelToken,
      );

      await for (final tok in stream) {
        if (!mounted) break;
        setState(() {
          _streamingBuffer += tok;
          _streamTokenCount++;
        });
      }

      final elapsedMs = _streamStartedAt == null
          ? 0
          : DateTime.now().difference(_streamStartedAt!).inMilliseconds;
      final tps = elapsedMs > 0
          ? (_streamTokenCount / (elapsedMs / 1000.0)).toStringAsFixed(1)
          : '0.0';
      final assistantMsg = AiChatMessage(
        role: 'assistant',
        text: _streamingBuffer.trim().isEmpty
            ? '(No output generated)'
            : _streamingBuffer,
        timestamp: DateTime.now().toUtc(),
      );
      final doneConv = convWithUser.copyWith(
        messages: [...convWithUser.messages, assistantMsg],
        updatedAt: DateTime.now().toUtc(),
      );
      await AiChatEngine.saveConversation(doneConv);
      final convs = await AiChatEngine.loadConversations();
      if (mounted) {
        setState(() {
          _activeConv = doneConv;
          _conversations = convs;
          _streaming = false;
          _lastGenStats =
              '$_streamTokenCount chunks • ${(elapsedMs / 1000.0).toStringAsFixed(1)}s ($tps/s)';
        });
      }
    } catch (e) {
      final errMsg = AiChatMessage(
        role: 'error',
        text: 'Inference failed: $e',
        timestamp: DateTime.now().toUtc(),
      );
      final errConv = convWithUser.copyWith(
        messages: [...convWithUser.messages, errMsg],
        updatedAt: DateTime.now().toUtc(),
      );
      await AiChatEngine.saveConversation(errConv);
      if (mounted) {
        setState(() {
          _activeConv = errConv;
          _streaming = false;
        });
      }
    }
  }

  Future<bool> _showExperimentalWarningDialog(
    ModelCompatibilityReport report,
  ) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Model Compatibility: ${report.level.label}'),
        content: Text(
          '${report.reasons.join('\n')}\n\nContinuing may cause slow inference, overheating, or out-of-memory termination by Android.\n\n${report.recommendedAction}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Choose Recommended'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continue Anyway'),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  ({
    String key,
    String label,
    String kind,
    String baseUrlOrPath,
    String modelName,
    String? apiKey,
    LocalAiModel? localModel,
  })? _resolveTarget(
    List<AiProvider> providers,
    List<LocalAiModel> localModels,
  ) {
    if (_providerMode == 'on_device') {
      final lm = localModels
              .where((m) => 'model:${m.id}' == _selectedTargetKey)
              .firstOrNull ??
          localModels.firstOrNull;
      if (lm == null) return null;
      return (
        key: 'model:${lm.id}',
        label: '${lm.name} (${lm.quantization})',
        kind: 'local_gguf',
        baseUrlOrPath: lm.filePath,
        modelName: lm.name,
        apiKey: null,
        localModel: lm,
      );
    }

    final wantCloud = _providerMode == 'cloud';
    final filtered = providers
        .where((p) =>
            wantCloud ? p.kind.startsWith('cloud_') : !p.kind.startsWith('cloud_'))
        .toList();
    final prov = filtered
            .where((p) => 'prov:${p.id}' == _selectedTargetKey)
            .firstOrNull ??
        filtered.firstOrNull;
    if (prov == null) return null;
    return (
      key: 'prov:${prov.id}',
      label: '${prov.name} • ${prov.modelName ?? ''}',
      kind: prov.kind,
      baseUrlOrPath: prov.baseUrl ?? '',
      modelName: prov.modelName ?? '',
      apiKey: prov.apiKeyRef,
      localModel: null,
    );
  }

  Future<void> _importLocalModel() async {
    final res = await FilePicker.pickFile(
      dialogTitle: 'Select .gguf or .onnx model file',
      type: FileType.any,
    );
    final path = res?.path;
    if (path == null) return;

    _importCancelled = false;
    setState(() {
      _importingModel = true;
      _importProgress = 0;
    });
    try {
      final imported = await AiModelsCatalogHelper.importModelFile(
        sourcePath: path,
        onProgress: (copied, total) {
          if (mounted && total > 0) {
            setState(() => _importProgress = copied / total);
          }
        },
        isCancelled: () => _importCancelled,
      );
      final id = 'local_${DateTime.now().millisecondsSinceEpoch}';
      await _db.into(_db.localAiModels).insertOnConflictUpdate(
            LocalAiModelsCompanion.insert(
              id: id,
              name: imported.name,
              filePath: imported.filePath,
              format: imported.format,
              sizeBytes: imported.sizeBytes,
              estimatedRamBytes: imported.estimatedRamBytes,
              quantization: Value(imported.quantization),
              createdAt: DateTime.now(),
            ),
          );
      if (!mounted) return;
      setState(() {
        _importingModel = false;
        _providerMode = 'on_device';
        _selectedTargetKey = 'model:$id';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${imported.name} (${imported.quantization}) • SHA-256 verified',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _importingModel = false);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Model Import Blocked'),
          content: Text(e.toString()),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _downloadCuratedModel(CuratedGgufModel model) async {
    if (_downloadingModelId != null) return;
    final diag = NexoraLlamaFfiEngine.diagnose(
      optionalModulePath: _optionalLlamaPath,
    );
    final report = AiModelsCatalogHelper.evaluateCompatibility(
      format: model.format,
      modelSizeBytes: model.expectedBytes,
      estimatedRamBytes: model.estimatedRamBytes,
      contextLength: _nCtx,
      isArm64Android: !Platform.isAndroid || diag.abi.contains('arm64'),
      nativeLlamaAvailable: !Platform.isAndroid || diag.isAvailable,
      deviceTotalRamBytes: _deviceTotalRamBytes,
      deviceAvailRamBytes: _deviceAvailRamBytes,
      availableStorageBytes: null,
      notesOrFileName: model.name,
    );
    if (report.level == ModelCompatibilityLevel.experimental) {
      final cont = await _showExperimentalWarningDialog(report);
      if (!cont) return;
    }

    _downloadCancelToken = CancelToken();
    final dlStartedAt = DateTime.now();
    setState(() {
      _downloadingModelId = model.id;
      _downloadProgress = 0;
      _downloadStatus = 'Probing 6x parallel download...';
    });

    try {
      final fileName = '${model.id}_${model.quantization.toLowerCase()}.gguf';
      final dl = await AiChatEngine.downloadResumableGguf(
        url: model.downloadUrl,
        fileName: fileName,
        expectedSha256Prefix: model.sha256Prefix,
        cancelToken: _downloadCancelToken,
        onProgress: (rec, tot) {
          if (mounted) {
            final elapsedSec =
                DateTime.now().difference(dlStartedAt).inMilliseconds / 1000.0;
            final mbPerSec = elapsedSec > 0.2
                ? ((rec / (1024 * 1024)) / elapsedSec).toStringAsFixed(1)
                : '0.0';
            setState(() {
              _downloadProgress = tot > 0 ? rec / tot : 0;
              _downloadStatus =
                  '${(rec / (1024 * 1024)).toStringAsFixed(1)} MB${tot > 0 ? " / ${(tot / (1024 * 1024)).toStringAsFixed(1)} MB" : ""} • $mbPerSec MB/s';
            });
          }
        },
      );
      await _db.into(_db.localAiModels).insertOnConflictUpdate(
            LocalAiModelsCompanion.insert(
              id: model.id,
              name: model.name,
              filePath: dl.path,
              format: 'gguf',
              sizeBytes: await File(dl.path).length(),
              estimatedRamBytes: dl.header.estimateRamBytes(runtimeContext: _nCtx),
              quantization: Value(dl.header.quantization),
              createdAt: DateTime.now(),
            ),
          );
      if (!mounted) return;
      setState(() {
        _downloadingModelId = null;
        _providerMode = 'on_device';
        _selectedTargetKey = 'model:${model.id}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloadingModelId = null;
        _downloadStatus = 'Download failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final providersAsync = ref.watch(aiProvidersProvider);
    final modelsAsync = ref.watch(localAiModelsProvider);
    final providers = providersAsync.value ?? const <AiProvider>[];
    final localModels = modelsAsync.value ?? const <LocalAiModel>[];

    return NexoraScaffold(
      moduleId: 'ai_center',
      title: 'AI Center',
      subtitle: 'Offline GGUF • Termux & LAN Servers • Multimodal',
      bottom: TabBar(
        controller: _tabs,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        tabs: const [
          Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Chat'),
          Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Models'),
          Tab(icon: Icon(Icons.image_outlined), text: 'Image'),
          Tab(icon: Icon(Icons.movie_outlined), text: 'Video'),
          Tab(icon: Icon(Icons.hub_outlined), text: 'Connections'),
        ],
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildChatTab(providers, localModels),
          _buildModelsTab(localModels),
          const AiImageGenTab(),
          const AiVideoGenTab(),
          AiConnectionsTab(
            providers: providers,
            nCtx: _nCtx,
            nThreads: _nThreads,
            temperature: _temperature,
            optionalLlamaPath: _optionalLlamaPath,
            deviceTotalRamBytes: _deviceTotalRamBytes,
            onSaveRuntimePrefs: _saveRuntimePrefs,
            onAddProvider: ({
              required String name,
              required String kind,
              required String baseUrl,
              required String modelName,
              String? apiKey,
            }) async {
              final id = 'prov_${DateTime.now().millisecondsSinceEpoch}';
              String? storedKeyRef;
              if (apiKey != null && apiKey.isNotEmpty) {
                storedKeyRef = apiKey;
                await _security.writeSecret('ai_key_$id', apiKey);
              }
              await _db.into(_db.aiProviders).insertOnConflictUpdate(
                    AiProvidersCompanion.insert(
                      id: id,
                      name: name,
                      kind: kind,
                      baseUrl: Value(baseUrl),
                      modelName: Value(modelName),
                      apiKeyRef: Value(storedKeyRef),
                      createdAt: DateTime.now(),
                    ),
                  );
              if (mounted) {
                setState(() {
                  _providerMode =
                      kind.startsWith('cloud_') ? 'cloud' : 'my_server';
                  _selectedTargetKey = 'prov:$id';
                });
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('Saved $name')),
                );
              }
            },
            onDeleteProvider: (prov) async {
              await (_db.delete(_db.aiProviders)
                    ..where((t) => t.id.equals(prov.id)))
                  .go();
              await _security.deleteSecret('ai_key_${prov.id}');
            },
            onRepairNativeModule: _repairNativeModule,
            onClearAllAiData: () async {
              for (final c in _conversations) {
                await AiChatEngine.deleteConversation(c.id);
              }
              for (final d in _ragDocs) {
                await PdfRagEngine.deleteDocument(d.id);
              }
              if (mounted) {
                setState(() {
                  _conversations = const [];
                  _ragDocs = const [];
                  _activeRagDocIds.clear();
                  _activeConv = AiConversation(
                    id: 'conv_${DateTime.now().millisecondsSinceEpoch}',
                    title: 'New Chat',
                    updatedAt: DateTime.now().toUtc(),
                  );
                });
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChatTab(
    List<AiProvider> providers,
    List<LocalAiModel> localModels,
  ) {
    final target = _resolveTarget(providers, localModels);
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Unified Provider Selector Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'on_device', label: Text('On device')),
                    ButtonSegment(value: 'my_server', label: Text('My server')),
                    ButtonSegment(value: 'cloud', label: Text('Cloud API')),
                  ],
                  selected: {_providerMode},
                  onSelectionChanged: (s) {
                    setState(() => _providerMode = s.first);
                  },
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Conversations & System Prompt',
                  icon: const Icon(Icons.forum_outlined),
                  onPressed: () => _showConversationsSheet(),
                ),
                IconButton(
                  tooltip: 'New Chat',
                  icon: const Icon(Icons.add_comment_outlined),
                  onPressed: () {
                    setState(() {
                      _activeConv = AiConversation(
                        id: 'conv_${DateTime.now().millisecondsSinceEpoch}',
                        title: 'New Chat',
                        updatedAt: DateTime.now().toUtc(),
                      );
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        // Active Target Banner
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(
                _providerMode == 'cloud'
                    ? Icons.cloud_outlined
                    : _providerMode == 'my_server'
                        ? Icons.dns_outlined
                        : Icons.memory_rounded,
                size: 16,
                color: cs.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  target?.label ??
                      'No ${_providerMode == "on_device" ? "local GGUF model" : "server/provider"} selected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (_lastGenStats.isNotEmpty)
                Text(
                  _lastGenStats,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
            ],
          ),
        ),
        // Attached RAG Documents Bar
        if (_ragDocs.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                FilterChip(
                  label: Text(_documentOnlyMode ? 'Doc-Only' : 'Doc + AI'),
                  selected: _documentOnlyMode,
                  onSelected: (v) => setState(() => _documentOnlyMode = v),
                ),
                const SizedBox(width: 6),
                for (final doc in _ragDocs) ...[
                  FilterChip(
                    label: Text('${doc.name} (${doc.pageCount}p)'),
                    selected: _activeRagDocIds.contains(doc.id),
                    onDeleted: () async {
                      await PdfRagEngine.deleteDocument(doc.id);
                      final docs = await PdfRagEngine.loadDocuments();
                      if (mounted) {
                        setState(() {
                          _ragDocs = docs;
                          _activeRagDocIds.remove(doc.id);
                        });
                      }
                    },
                    onSelected: (v) => setState(() {
                      if (v) {
                        _activeRagDocIds.add(doc.id);
                      } else {
                        _activeRagDocIds.remove(doc.id);
                      }
                    }),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        const Divider(height: 1),
        // Messages List
        Expanded(
          child: _activeConv.messages.isEmpty && !_streaming
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, size: 36, color: cs.primary),
                        const SizedBox(height: 8),
                        Text(
                          'Ask anything or attach a PDF for page-cited answers.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _activeConv.messages.length + (_streaming ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final isStreamItem =
                        _streaming && idx == _activeConv.messages.length;
                    final msg = isStreamItem
                        ? AiChatMessage(
                            role: 'assistant',
                            text: _streamingBuffer.isEmpty
                                ? 'Generating...'
                                : _streamingBuffer,
                            timestamp: DateTime.now(),
                          )
                        : _activeConv.messages[idx];
                    final isUser = msg.role == 'user';
                    final isErr = msg.role == 'error';
                    return Align(
                      alignment:
                          isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 560),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isErr
                              ? cs.errorContainer
                              : isUser
                                  ? cs.primaryContainer
                                  : cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (msg.attachmentName != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  'Attached: ${msg.attachmentName}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                            SelectableText(msg.text),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        // Composer
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Attach PDF / TXT / MD',
                  onPressed: _indexingDoc ? null : _attachRagDocument,
                  icon: _indexingDoc
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.attach_file_rounded),
                ),
                Expanded(
                  child: TextField(
                    controller: _promptCtrl,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Message NEXORA AI...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (_streaming)
                  IconButton.filled(
                    tooltip: 'Stop Generation',
                    onPressed: () {
                      NexoraLlamaFfiEngine.requestStop();
                      _httpCancelToken?.cancel();
                    },
                    icon: const Icon(Icons.stop_rounded),
                  )
                else
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: () => _sendMessage(providers, localModels),
                    icon: const Icon(Icons.send_rounded),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModelsTab(List<LocalAiModel> localModels) {
    final query = _modelSearchCtrl.text.trim().toLowerCase();
    final filteredCatalog = AiPresetsCatalog.curatedModels.where((m) {
      if (_modelCategory != 'all' && m.category != _modelCategory) return false;
      if (query.isNotEmpty &&
          !m.name.toLowerCase().contains(query) &&
          !m.category.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    final diag = NexoraLlamaFfiEngine.diagnose(
      optionalModulePath: _optionalLlamaPath,
    );

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _modelSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search GGUF / coding / abliterated...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _importingModel ? null : _importLocalModel,
              icon: const Icon(Icons.file_upload_outlined, size: 18),
              label: const Text('Import'),
            ),
          ],
        ),
        if (_importingModel) ...[
          const SizedBox(height: 8),
          LinearProgressIndicator(value: _importProgress),
          TextButton(
            onPressed: () => _importCancelled = true,
            child: const Text('Cancel Import'),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            for (final cat in ['all', 'general', 'coding', 'reasoning', 'abliterated'])
              ChoiceChip(
                label: Text(cat == 'abliterated' ? 'Abliterated' : cat[0].toUpperCase() + cat.substring(1)),
                selected: _modelCategory == cat,
                onSelected: (_) => setState(() => _modelCategory = cat),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Downloaded & Imported Models (${localModels.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        if (localModels.isEmpty)
          const Text('No local models installed yet. Download or import a .gguf file.')
        else
          for (final lm in localModels) ...[
            Builder(
              builder: (_) {
                final compat = AiModelsCatalogHelper.evaluateCompatibility(
                  format: lm.format,
                  modelSizeBytes: lm.sizeBytes,
                  estimatedRamBytes: lm.estimatedRamBytes,
                  contextLength: _nCtx,
                  isArm64Android: !Platform.isAndroid || diag.abi.contains('arm64'),
                  nativeLlamaAvailable: !Platform.isAndroid || diag.isAvailable,
                  deviceTotalRamBytes: _deviceTotalRamBytes,
                  deviceAvailRamBytes: _deviceAvailRamBytes,
                  availableStorageBytes: null,
                  notesOrFileName: lm.filePath,
                );
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.memory),
                    title: Text('${lm.name} (${lm.quantization})'),
                    subtitle: Text(
                      '${(lm.sizeBytes / (1024 * 1024)).toStringAsFixed(0)} MB • ${compat.level.label}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _providerMode = 'on_device';
                              _selectedTargetKey = 'model:${lm.id}';
                              _tabs.animateTo(0);
                            });
                            _db.setSetting(_targetKeyPref, 'model:${lm.id}');
                          },
                          child: const Text('Use'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await (_db.delete(_db.localAiModels)
                                  ..where((t) => t.id.equals(lm.id)))
                                .go();
                            final f = File(lm.filePath);
                            if (await f.exists()) await f.delete();
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        const SizedBox(height: 14),
        Text(
          'Curated Hugging Face GGUF Library',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        for (final m in filteredCatalog)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${m.name} (${m.quantization})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Chip(
                        label: Text(
                          m.isAbliterated ? 'Abliterated' : m.category,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${m.author} • ${m.parameterCount} • ${m.sizeLabel} • ${m.license}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (m.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(m.notes, style: Theme.of(context).textTheme.bodySmall),
                  ],
                  if (_downloadingModelId == m.id) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _downloadProgress),
                    Text(_downloadStatus, style: Theme.of(context).textTheme.labelSmall),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _downloadingModelId == null
                            ? () => _downloadCuratedModel(m)
                            : null,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Download'),
                      ),
                      if (_downloadingModelId == m.id) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => _downloadCancelToken?.cancel(),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showConversationsSheet() async {
    final sysCtrl = TextEditingController(text: _activeConv.systemPrompt);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('System Prompt', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: sysCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final updated =
                      _activeConv.copyWith(systemPrompt: sysCtrl.text.trim());
                  await AiChatEngine.saveConversation(updated);
                  if (mounted) setState(() => _activeConv = updated);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save System Prompt'),
              ),
              const Divider(height: 24),
              Text(
                'Saved Conversations (${_conversations.length})',
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              for (final c in _conversations)
                ListTile(
                  title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${c.messages.length} messages'),
                  onTap: () {
                    setState(() => _activeConv = c);
                    Navigator.pop(ctx);
                  },
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await AiChatEngine.deleteConversation(c.id);
                      final list = await AiChatEngine.loadConversations();
                      if (mounted) setState(() => _conversations = list);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    sysCtrl.dispose();
  }
}
