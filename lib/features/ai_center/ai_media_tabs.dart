import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'ai_media_engine.dart';
import 'ai_server_manager.dart';

class AiImageGenTab extends StatefulWidget {
  const AiImageGenTab({super.key});

  @override
  State<AiImageGenTab> createState() => _AiImageGenTabState();
}

class _AiImageGenTabState extends State<AiImageGenTab> {
  MediaBackendKind _backend = MediaBackendKind.sdWebUi;
  final TextEditingController _urlCtrl =
      TextEditingController(text: 'http://192.168.1.50:7860');
  final TextEditingController _keyCtrl = TextEditingController();
  final TextEditingController _modelCtrl = TextEditingController();
  final TextEditingController _promptCtrl = TextEditingController();
  final TextEditingController _negCtrl =
      TextEditingController(text: 'blurry, low quality, deformed');

  int _width = 512;
  int _height = 512;
  int _steps = 20;
  final double _cfg = 7.0;
  final int _seed = -1;
  bool _busy = false;
  String? _status;
  String? _error;
  CancelToken? _cancel;
  List<GeneratedMediaItem> _history = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _cancel?.cancel();
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    _modelCtrl.dispose();
    _promptCtrl.dispose();
    _negCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final items = await AiMediaEngine.loadHistory(mediaType: 'image');
    if (mounted) setState(() => _history = items);
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      setState(() => _error = 'Enter a prompt first.');
      return;
    }
    if (_backend != MediaBackendKind.localUnavailable &&
        AiServerManager.isInsecureRemoteHttp(_urlCtrl.text)) {
      final proceed = await _confirmInsecureHttp(context, _urlCtrl.text);
      if (!proceed) return;
    }

    _cancel = CancelToken();
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Starting image generation...';
    });

    try {
      await AiMediaEngine.generateImage(
        backend: _backend,
        baseUrl: _urlCtrl.text,
        prompt: prompt,
        negativePrompt: _negCtrl.text.trim(),
        modelName: _modelCtrl.text.trim(),
        apiKey: _keyCtrl.text.trim(),
        width: _width,
        height: _height,
        steps: _steps,
        cfgScale: _cfg,
        seed: _seed,
        onStatus: (s) {
          if (mounted) setState(() => _status = s);
        },
        cancelToken: _cancel,
      );
      await _loadHistory();
      if (mounted) setState(() => _status = 'Generated and saved to history.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isLocalCheck = _backend == MediaBackendKind.localUnavailable;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text('Image Generation', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in [
              MediaBackendKind.localUnavailable,
              MediaBackendKind.sdWebUi,
              MediaBackendKind.comfyUi,
              MediaBackendKind.cloudOpenAi,
            ])
              ChoiceChip(
                label: Text(b.label),
                selected: _backend == b,
                onSelected: (_) => setState(() {
                  _backend = b;
                  _error = null;
                  if (b == MediaBackendKind.sdWebUi) {
                    _urlCtrl.text = 'http://192.168.1.50:7860';
                  } else if (b == MediaBackendKind.comfyUi) {
                    _urlCtrl.text = 'http://192.168.1.50:8188';
                  } else if (b == MediaBackendKind.cloudOpenAi) {
                    _urlCtrl.text = 'https://api.openai.com/v1';
                    _modelCtrl.text = 'gpt-image-1';
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLocalCheck)
          Card(
            color: cs.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: cs.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'On-Device Image Runtime Check',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(AiMediaEngine.checkLocalImageCapability()),
                  const SizedBox(height: 10),
                  const Text(
                    'Recommended Small Models (<=4 GB RAM/VRAM via SD WebUI / ComfyUI / Termux):',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '• SD-Turbo (1–4 steps, ~2.1 GB FP16) — fastest 512×512\n'
                    '• LCM-Dreamshaper-v7 (4–6 steps, ~2.0 GB) — crisp portraits\n'
                    '• Stable Diffusion 1.5 Q4_0 / Q8_0 via stable-diffusion.cpp (~1.1–2.2 GB)',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else ...[
          TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'Endpoint URL',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _modelCtrl,
                  decoration: InputDecoration(
                    labelText: _backend == MediaBackendKind.cloudOpenAi
                        ? 'Model (e.g. gpt-image-1, dall-e-3)'
                        : 'Checkpoint / Model (optional)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              if (_backend == MediaBackendKind.cloudOpenAi) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _keyCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _promptCtrl,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Prompt',
              hintText: 'Describe the image to generate...',
              border: OutlineInputBorder(),
            ),
          ),
          if (_backend != MediaBackendKind.cloudOpenAi) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _negCtrl,
              decoration: const InputDecoration(
                labelText: 'Negative Prompt',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<String>(
                value: '${_width}x$_height',
                items: const [
                  DropdownMenuItem(value: '512x512', child: Text('512 × 512')),
                  DropdownMenuItem(value: '768x768', child: Text('768 × 768')),
                  DropdownMenuItem(value: '1024x1024', child: Text('1024 × 1024')),
                  DropdownMenuItem(value: '1024x576', child: Text('1024 × 576 (16:9)')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  final parts = v.split('x');
                  setState(() {
                    _width = int.parse(parts[0]);
                    _height = int.parse(parts[1]);
                  });
                },
              ),
              if (_backend != MediaBackendKind.cloudOpenAi) ...[
                Chip(label: Text('Steps: $_steps')),
                SizedBox(
                  width: 120,
                  child: Slider(
                    value: _steps.toDouble(),
                    min: 8,
                    max: 50,
                    divisions: 42,
                    onChanged: (v) => setState(() => _steps = v.round()),
                  ),
                ),
                Chip(label: Text('CFG: ${_cfg.toStringAsFixed(1)}')),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _generate,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(_busy ? 'Generating...' : 'Generate Image'),
                ),
              ),
              if (_busy) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _cancel?.cancel(),
                  child: const Text('Cancel'),
                ),
              ],
            ],
          ),
        ],
        if (_status != null) ...[
          const SizedBox(height: 8),
          Text(_status!, style: Theme.of(context).textTheme.bodySmall),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: cs.error)),
        ],
        const SizedBox(height: 16),
        Text(
          'Generation History (${_history.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (_history.isEmpty)
          const Text('No generated images yet.')
        else
          for (final item in _history)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (File(item.filePath).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(item.filePath),
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      item.prompt,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${item.backend} • ${item.width}x${item.height} • ${item.modelName}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => SharePlus.instance.share(
                            ShareParams(files: [XFile(item.filePath)]),
                          ),
                          icon: const Icon(Icons.share, size: 18),
                          label: const Text('Share'),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await AiMediaEngine.deleteHistoryItem(
                              item.id,
                              deleteFile: true,
                            );
                            await _loadHistory();
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Delete'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class AiVideoGenTab extends StatefulWidget {
  const AiVideoGenTab({super.key});

  @override
  State<AiVideoGenTab> createState() => _AiVideoGenTabState();
}

class _AiVideoGenTabState extends State<AiVideoGenTab> {
  MediaBackendKind _backend = MediaBackendKind.localUnavailable;
  final TextEditingController _urlCtrl =
      TextEditingController(text: 'http://192.168.1.50:8188');
  final TextEditingController _keyCtrl = TextEditingController();
  final TextEditingController _promptCtrl = TextEditingController();
  String? _startFramePath;
  Map<String, dynamic>? _comfyWorkflow;
  String? _workflowName;
  final int _fps = 8;
  final int _duration = 2;
  bool _busy = false;
  String? _status;
  String? _error;
  CancelToken? _cancel;
  List<GeneratedMediaItem> _history = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _cancel?.cancel();
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final items = await AiMediaEngine.loadHistory(mediaType: 'video');
    if (mounted) setState(() => _history = items);
  }

  Future<void> _pickWorkflow() async {
    final res = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (res?.path == null) return;
    final f = File(res!.path!);
    final parsed = jsonDecode(await f.readAsString());
    if (parsed is Map<String, dynamic>) {
      setState(() {
        _comfyWorkflow = parsed;
        _workflowName = p.basename(f.path);
      });
    }
  }

  Future<void> _pickStartFrame() async {
    final res = await FilePicker.pickFile(type: FileType.image);
    if (res?.path != null) {
      setState(() => _startFramePath = res!.path);
    }
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      setState(() => _error = 'Enter a prompt first.');
      return;
    }
    if (_backend != MediaBackendKind.localUnavailable &&
        AiServerManager.isInsecureRemoteHttp(_urlCtrl.text)) {
      final proceed = await _confirmInsecureHttp(context, _urlCtrl.text);
      if (!proceed) return;
    }
    _cancel = CancelToken();
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Starting video job...';
    });
    try {
      await AiMediaEngine.generateVideo(
        backend: _backend,
        baseUrl: _urlCtrl.text,
        prompt: prompt,
        apiKey: _keyCtrl.text.trim(),
        startFramePath: _startFramePath,
        fps: _fps,
        durationSeconds: _duration,
        comfyVideoWorkflow: _comfyWorkflow,
        onStatus: (s) {
          if (mounted) setState(() => _status = s);
        },
        cancelToken: _cancel,
      );
      await _loadHistory();
      if (mounted) setState(() => _status = 'Video saved to history.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isLocalCheck = _backend == MediaBackendKind.localUnavailable;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text('Video Generation', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in [
              MediaBackendKind.localUnavailable,
              MediaBackendKind.comfyUi,
              MediaBackendKind.customVideoHttp,
            ])
              ChoiceChip(
                label: Text(b.label),
                selected: _backend == b,
                onSelected: (_) => setState(() {
                  _backend = b;
                  _error = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLocalCheck)
          Card(
            color: cs.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.videocam_off_outlined, color: cs.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'On-Device Video Runtime Check',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(AiMediaEngine.checkLocalVideoCapability()),
                  const SizedBox(height: 10),
                  const Text(
                    'Recommended Lightweight Video Models (PC/LAN Server <=4–6 GB VRAM):',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '• AnimateDiff-Lightning (2–4 steps + SD 1.5, ~3.5 GB VRAM)\n'
                    '• Wan 2.1 T2V-1.3B (quantized GGUF/FP8 via ComfyUI, ~4–6 GB VRAM)',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          )
        else ...[
          TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'Video Server Endpoint',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _keyCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'API Key / Bearer Token (optional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _promptCtrl,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Prompt (Text-to-Video / Image-to-Video)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _pickStartFrame,
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _startFramePath == null
                      ? 'Start Frame (optional)'
                      : p.basename(_startFramePath!),
                ),
              ),
              if (_backend == MediaBackendKind.comfyUi)
                OutlinedButton.icon(
                  onPressed: _pickWorkflow,
                  icon: const Icon(Icons.account_tree_outlined),
                  label: Text(_workflowName ?? 'Load ComfyUI API Workflow (.json)'),
                ),
              Chip(label: Text('$_fps FPS • ${_duration}s')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _generate,
                  icon: const Icon(Icons.movie_creation_outlined),
                  label: Text(_busy ? 'Generating...' : 'Generate Video'),
                ),
              ),
              if (_busy) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _cancel?.cancel(),
                  child: const Text('Cancel'),
                ),
              ],
            ],
          ),
        ],
        if (_status != null) ...[
          const SizedBox(height: 8),
          Text(_status!, style: Theme.of(context).textTheme.bodySmall),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: cs.error)),
        ],
        const SizedBox(height: 16),
        Text(
          'Video History (${_history.length})',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        if (_history.isEmpty)
          const Text('No generated videos yet.')
        else
          for (final item in _history)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.video_file_outlined),
                title: Text(
                  item.prompt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${item.backend} • ${p.basename(item.filePath)}'),
                trailing: IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(files: [XFile(item.filePath)]),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

Future<bool> _confirmInsecureHttp(BuildContext context, String url) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Unencrypted Remote HTTP'),
      content: Text(
        'The endpoint "$url" uses unencrypted HTTP over a non-LAN address. Prompts and API keys could be intercepted. Prefer HTTPS or a VPN tunnel (Tailscale/WireGuard). Continue anyway?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  return res ?? false;
}

Future<Directory> getAiModelsRootDir() async {
  final root = await getApplicationSupportDirectory();
  final dir = Directory(p.join(root.path, 'ai_models'));
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}
