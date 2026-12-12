import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum MediaBackendKind {
  localUnavailable('On this device', 'Local diffusion runtime check'),
  sdWebUi('SD WebUI (A1111)', 'Stable Diffusion WebUI / Forge HTTP API'),
  comfyUi('ComfyUI Server', 'ComfyUI /prompt workflow API'),
  cloudOpenAi('Cloud Image API', 'OpenAI /images/generations-compatible API'),
  customVideoHttp('Custom Video Server', 'Authenticated HTTP video API');

  const MediaBackendKind(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

class GeneratedMediaItem {
  const GeneratedMediaItem({
    required this.id,
    required this.mediaType, // 'image' | 'video'
    required this.backend,
    required this.prompt,
    required this.negativePrompt,
    required this.filePath,
    required this.width,
    required this.height,
    required this.steps,
    required this.seed,
    required this.modelName,
    required this.createdAt,
  });

  final String id;
  final String mediaType;
  final String backend;
  final String prompt;
  final String negativePrompt;
  final String filePath;
  final int width;
  final int height;
  final int steps;
  final int seed;
  final String modelName;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'mediaType': mediaType,
        'backend': backend,
        'prompt': prompt,
        'negativePrompt': negativePrompt,
        'filePath': filePath,
        'width': width,
        'height': height,
        'steps': steps,
        'seed': seed,
        'modelName': modelName,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory GeneratedMediaItem.fromJson(Map<String, dynamic> m) =>
      GeneratedMediaItem(
        id: (m['id'] as String?) ?? '',
        mediaType: (m['mediaType'] as String?) ?? 'image',
        backend: (m['backend'] as String?) ?? '',
        prompt: (m['prompt'] as String?) ?? '',
        negativePrompt: (m['negativePrompt'] as String?) ?? '',
        filePath: (m['filePath'] as String?) ?? '',
        width: (m['width'] as num?)?.toInt() ?? 512,
        height: (m['height'] as num?)?.toInt() ?? 512,
        steps: (m['steps'] as num?)?.toInt() ?? 20,
        seed: (m['seed'] as num?)?.toInt() ?? -1,
        modelName: (m['modelName'] as String?) ?? '',
        createdAt: DateTime.tryParse((m['createdAt'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );
}

class AiMediaEngine {
  const AiMediaEngine._();

  static String checkLocalImageCapability() =>
      'Unavailable on-device: NEXORA bundles libnexora_llama.so (text LLM only) and does not bundle a local Stable Diffusion / ONNX diffusion runtime to keep the APK small. Connect SD WebUI, ComfyUI on your PC/LAN, or a Cloud Image API.';

  static String checkLocalVideoCapability() =>
      'Unavailable on-device: Local video diffusion models require desktop-class GPU VRAM. Connect a ComfyUI server on your PC/LAN or a Cloud/Custom Video API.';

  static Future<Directory> _genDir(String sub) async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'ai_generations', sub));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<List<GeneratedMediaItem>> loadHistory({String? mediaType}) async {
    try {
      final dir = await _genDir('');
      final f = File(p.join(dir.path, 'history.json'));
      if (!await f.exists()) return const [];
      final raw = jsonDecode(await f.readAsString()) as List<dynamic>;
      final items = raw
          .whereType<Map<String, dynamic>>()
          .map(GeneratedMediaItem.fromJson)
          .where((item) => mediaType == null || item.mediaType == mediaType)
          .toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _appendHistory(GeneratedMediaItem item) async {
    final existing = await loadHistory();
    final updated = [item, ...existing.where((e) => e.id != item.id)];
    final dir = await _genDir('');
    final f = File(p.join(dir.path, 'history.json'));
    await f.writeAsString(
      jsonEncode(updated.map((e) => e.toJson()).toList(growable: false)),
      flush: true,
    );
  }

  static Future<void> deleteHistoryItem(String id, {bool deleteFile = false}) async {
    final existing = await loadHistory();
    final target = existing.where((e) => e.id == id).firstOrNull;
    if (deleteFile && target != null) {
      final f = File(target.filePath);
      if (await f.exists()) await f.delete();
    }
    final updated = existing.where((e) => e.id != id).toList(growable: false);
    final dir = await _genDir('');
    final hf = File(p.join(dir.path, 'history.json'));
    await hf.writeAsString(
      jsonEncode(updated.map((e) => e.toJson()).toList(growable: false)),
      flush: true,
    );
  }

  /// Generates an image via a real configured backend (`sdWebUi`, `comfyUi`, or `cloudOpenAi`).
  static Future<List<GeneratedMediaItem>> generateImage({
    required MediaBackendKind backend,
    required String baseUrl,
    required String prompt,
    String negativePrompt = '',
    String modelName = '',
    String? apiKey,
    int width = 512,
    int height = 512,
    int steps = 20,
    double cfgScale = 7.0,
    int seed = -1,
    String sampler = 'DPM++ 2M Karras',
    int batchSize = 1,
    Map<String, dynamic>? comfyWorkflowOverride,
    void Function(String status)? onStatus,
    CancelToken? cancelToken,
    Dio? dio,
  }) async {
    if (backend == MediaBackendKind.localUnavailable) {
      throw UnsupportedError(checkLocalImageCapability());
    }
    final cleanBase = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (cleanBase.isEmpty) {
      throw const FormatException('Server/API base URL is required.');
    }
    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(minutes: 5),
          ),
        );
    final outDir = await _genDir('images');
    final results = <GeneratedMediaItem>[];

    if (backend == MediaBackendKind.sdWebUi) {
      onStatus?.call('Sending txt2img request to SD WebUI...');
      final resp = await client.post<Map<String, dynamic>>(
        '$cleanBase/sdapi/v1/txt2img',
        cancelToken: cancelToken,
        options: Options(
          headers: {
            if (apiKey != null && apiKey.isNotEmpty)
              'Authorization': 'Bearer $apiKey',
          },
        ),
        data: {
          'prompt': prompt,
          'negative_prompt': negativePrompt,
          'width': width,
          'height': height,
          'steps': steps,
          'cfg_scale': cfgScale,
          'seed': seed,
          'sampler_name': sampler,
          'batch_size': batchSize.clamp(1, 4),
          if (modelName.isNotEmpty)
            'override_settings': {'sd_model_checkpoint': modelName},
        },
      );
      final images = (resp.data?['images'] as List<dynamic>?) ?? const [];
      if (images.isEmpty) {
        throw StateError('SD WebUI returned no images.');
      }
      for (var i = 0; i < images.length; i++) {
        final b64 = images[i].toString().split(',').last;
        final bytes = base64Decode(b64);
        final id = 'img_${DateTime.now().millisecondsSinceEpoch}_$i';
        final file = File(p.join(outDir.path, '$id.png'));
        await file.writeAsBytes(bytes, flush: true);
        final item = GeneratedMediaItem(
          id: id,
          mediaType: 'image',
          backend: backend.label,
          prompt: prompt,
          negativePrompt: negativePrompt,
          filePath: file.path,
          width: width,
          height: height,
          steps: steps,
          seed: seed,
          modelName: modelName.isEmpty ? 'SD WebUI' : modelName,
          createdAt: DateTime.now().toUtc(),
        );
        await _appendHistory(item);
        results.add(item);
      }
      return results;
    }

    if (backend == MediaBackendKind.cloudOpenAi) {
      onStatus?.call('Requesting image from Cloud API...');
      final resp = await client.post<Map<String, dynamic>>(
        '$cleanBase/images/generations',
        cancelToken: cancelToken,
        options: Options(
          headers: {
            if (apiKey != null && apiKey.isNotEmpty)
              'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': ?(modelName.isNotEmpty ? modelName : null),
          'prompt': prompt,
          'n': batchSize.clamp(1, 4),
          'size': '${width}x$height',
        },
      );
      final data = (resp.data?['data'] as List<dynamic>?) ?? const [];
      if (data.isEmpty) {
        throw StateError('Cloud Image API returned no image data.');
      }
      for (var i = 0; i < data.length; i++) {
        final entry = data[i] as Map<String, dynamic>;
        List<int> bytes;
        final b64 = entry['b64_json'] as String?;
        final imgUrl = entry['url'] as String?;
        if (b64 != null && b64.isNotEmpty) {
          bytes = base64Decode(b64);
        } else if (imgUrl != null && imgUrl.isNotEmpty) {
          final dl = await client.get<List<int>>(
            imgUrl,
            cancelToken: cancelToken,
            options: Options(responseType: ResponseType.bytes),
          );
          bytes = dl.data ?? const [];
        } else {
          continue;
        }
        final id = 'img_${DateTime.now().millisecondsSinceEpoch}_$i';
        final file = File(p.join(outDir.path, '$id.png'));
        await file.writeAsBytes(bytes, flush: true);
        final item = GeneratedMediaItem(
          id: id,
          mediaType: 'image',
          backend: backend.label,
          prompt: prompt,
          negativePrompt: negativePrompt,
          filePath: file.path,
          width: width,
          height: height,
          steps: steps,
          seed: seed,
          modelName: modelName.isEmpty ? 'cloud-image' : modelName,
          createdAt: DateTime.now().toUtc(),
        );
        await _appendHistory(item);
        results.add(item);
      }
      return results;
    }

    // ComfyUI workflow execution
    onStatus?.call('Queuing ComfyUI workflow...');
    final workflow = comfyWorkflowOverride ??
        _defaultComfyImageWorkflow(
          prompt: prompt,
          negativePrompt: negativePrompt,
          checkpoint: modelName,
          width: width,
          height: height,
          steps: steps,
          cfg: cfgScale,
          seed: seed < 0 ? DateTime.now().millisecondsSinceEpoch % 100000000 : seed,
        );
    final queueResp = await client.post<Map<String, dynamic>>(
      '$cleanBase/prompt',
      cancelToken: cancelToken,
      data: {'prompt': workflow},
    );
    final nodeErrors = queueResp.data?['node_errors'];
    if (nodeErrors is Map && nodeErrors.isNotEmpty) {
      throw StateError('ComfyUI missing/invalid node error: $nodeErrors');
    }
    final promptId = queueResp.data?['prompt_id'] as String?;
    if (promptId == null || promptId.isEmpty) {
      throw StateError('ComfyUI did not return a prompt_id.');
    }

    final outputs = await _pollComfyHistory(
      client: client,
      cleanBase: cleanBase,
      promptId: promptId,
      onStatus: onStatus,
      cancelToken: cancelToken,
    );
    for (final nodeOut in outputs.values) {
      if (nodeOut is! Map<String, dynamic>) continue;
      final imgs = nodeOut['images'] as List<dynamic>? ?? const [];
      for (var i = 0; i < imgs.length; i++) {
        final im = imgs[i] as Map<String, dynamic>;
        final fname = im['filename'] as String? ?? '';
        final sub = im['subfolder'] as String? ?? '';
        final type = im['type'] as String? ?? 'output';
        if (fname.isEmpty) continue;
        final dl = await client.get<List<int>>(
          '$cleanBase/view',
          queryParameters: {'filename': fname, 'subfolder': sub, 'type': type},
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.bytes),
        );
        final id = 'img_${DateTime.now().millisecondsSinceEpoch}_$i';
        final file = File(p.join(outDir.path, '$id.png'));
        await file.writeAsBytes(dl.data ?? const [], flush: true);
        final item = GeneratedMediaItem(
          id: id,
          mediaType: 'image',
          backend: backend.label,
          prompt: prompt,
          negativePrompt: negativePrompt,
          filePath: file.path,
          width: width,
          height: height,
          steps: steps,
          seed: seed,
          modelName: modelName.isEmpty ? 'ComfyUI' : modelName,
          createdAt: DateTime.now().toUtc(),
        );
        await _appendHistory(item);
        results.add(item);
      }
    }
    if (results.isEmpty) {
      throw StateError('ComfyUI finished but produced no output images.');
    }
    return results;
  }

  /// Generates a video via ComfyUI video workflow or an authenticated custom HTTP video API.
  static Future<GeneratedMediaItem> generateVideo({
    required MediaBackendKind backend,
    required String baseUrl,
    required String prompt,
    String negativePrompt = '',
    String modelName = '',
    String? apiKey,
    String? startFramePath,
    int width = 512,
    int height = 512,
    int fps = 8,
    int durationSeconds = 2,
    int seed = -1,
    Map<String, dynamic>? comfyVideoWorkflow,
    void Function(String status)? onStatus,
    CancelToken? cancelToken,
    Dio? dio,
  }) async {
    if (backend == MediaBackendKind.localUnavailable) {
      throw UnsupportedError(checkLocalVideoCapability());
    }
    final cleanBase = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (cleanBase.isEmpty) {
      throw const FormatException('Video server/API URL is required.');
    }
    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(minutes: 10),
          ),
        );
    final outDir = await _genDir('videos');

    if (backend == MediaBackendKind.customVideoHttp) {
      onStatus?.call('Submitting video generation job...');
      String? startFrameB64;
      if (startFramePath != null && File(startFramePath).existsSync()) {
        startFrameB64 = base64Encode(await File(startFramePath).readAsBytes());
      }
      final resp = await client.post<Map<String, dynamic>>(
        cleanBase,
        cancelToken: cancelToken,
        options: Options(
          headers: {
            if (apiKey != null && apiKey.isNotEmpty)
              'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'prompt': prompt,
          'negative_prompt': negativePrompt,
          'model': ?(modelName.isNotEmpty ? modelName : null),
          'width': width,
          'height': height,
          'fps': fps,
          'duration_seconds': durationSeconds,
          'seed': seed,
          'image_b64': ?startFrameB64,
        },
      );
      final data = resp.data ?? const <String, dynamic>{};
      final videoUrl = data['video_url'] as String? ?? data['url'] as String?;
      final videoB64 = data['video_b64'] as String?;
      List<int> bytes;
      if (videoB64 != null && videoB64.isNotEmpty) {
        bytes = base64Decode(videoB64);
      } else if (videoUrl != null && videoUrl.isNotEmpty) {
        onStatus?.call('Downloading generated video...');
        final dl = await client.get<List<int>>(
          videoUrl,
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.bytes),
        );
        bytes = dl.data ?? const [];
      } else {
        throw StateError(
          'Server response did not contain video_url, url, or video_b64.',
        );
      }
      final id = 'vid_${DateTime.now().millisecondsSinceEpoch}';
      final file = File(p.join(outDir.path, '$id.mp4'));
      await file.writeAsBytes(bytes, flush: true);
      final item = GeneratedMediaItem(
        id: id,
        mediaType: 'video',
        backend: backend.label,
        prompt: prompt,
        negativePrompt: negativePrompt,
        filePath: file.path,
        width: width,
        height: height,
        steps: fps * durationSeconds,
        seed: seed,
        modelName: modelName.isEmpty ? 'Custom Video API' : modelName,
        createdAt: DateTime.now().toUtc(),
      );
      await _appendHistory(item);
      return item;
    }

    // ComfyUI video workflow
    if (comfyVideoWorkflow == null) {
      throw const FormatException(
        'ComfyUI video generation requires a ComfyUI video workflow JSON (e.g. AnimateDiff / Wan / SVD exported in API format).',
      );
    }
    onStatus?.call('Queuing ComfyUI video workflow...');
    final queueResp = await client.post<Map<String, dynamic>>(
      '$cleanBase/prompt',
      cancelToken: cancelToken,
      data: {'prompt': comfyVideoWorkflow},
    );
    final nodeErrors = queueResp.data?['node_errors'];
    if (nodeErrors is Map && nodeErrors.isNotEmpty) {
      throw StateError('ComfyUI missing/invalid node error: $nodeErrors');
    }
    final promptId = queueResp.data?['prompt_id'] as String?;
    if (promptId == null || promptId.isEmpty) {
      throw StateError('ComfyUI did not return a prompt_id.');
    }
    final outputs = await _pollComfyHistory(
      client: client,
      cleanBase: cleanBase,
      promptId: promptId,
      onStatus: onStatus,
      cancelToken: cancelToken,
    );
    for (final nodeOut in outputs.values) {
      if (nodeOut is! Map<String, dynamic>) continue;
      final vids = (nodeOut['gifs'] as List<dynamic>?) ??
          (nodeOut['videos'] as List<dynamic>?) ??
          const [];
      for (final v in vids) {
        if (v is! Map<String, dynamic>) continue;
        final fname = v['filename'] as String? ?? '';
        if (fname.isEmpty) continue;
        final dl = await client.get<List<int>>(
          '$cleanBase/view',
          queryParameters: {
            'filename': fname,
            'subfolder': v['subfolder'] ?? '',
            'type': v['type'] ?? 'output',
          },
          cancelToken: cancelToken,
          options: Options(responseType: ResponseType.bytes),
        );
        final ext = p.extension(fname).isEmpty ? '.mp4' : p.extension(fname);
        final id = 'vid_${DateTime.now().millisecondsSinceEpoch}';
        final file = File(p.join(outDir.path, '$id$ext'));
        await file.writeAsBytes(dl.data ?? const [], flush: true);
        final item = GeneratedMediaItem(
          id: id,
          mediaType: 'video',
          backend: backend.label,
          prompt: prompt,
          negativePrompt: negativePrompt,
          filePath: file.path,
          width: width,
          height: height,
          steps: fps * durationSeconds,
          seed: seed,
          modelName: modelName.isEmpty ? 'ComfyUI Video' : modelName,
          createdAt: DateTime.now().toUtc(),
        );
        await _appendHistory(item);
        return item;
      }
    }
    throw StateError('ComfyUI finished without producing a video output.');
  }

  static Future<Map<String, dynamic>> _pollComfyHistory({
    required Dio client,
    required String cleanBase,
    required String promptId,
    void Function(String status)? onStatus,
    CancelToken? cancelToken,
  }) async {
    for (var attempt = 0; attempt < 90; attempt++) {
      if (cancelToken?.isCancelled ?? false) {
        throw StateError('Generation cancelled.');
      }
      onStatus?.call('Rendering on ComfyUI (${attempt * 2}s)...');
      await Future<void>.delayed(const Duration(seconds: 2));
      final hist = await client.get<Map<String, dynamic>>(
        '$cleanBase/history/$promptId',
        cancelToken: cancelToken,
      );
      final entry = hist.data?[promptId];
      if (entry is Map<String, dynamic>) {
        final outputs = entry['outputs'] as Map<String, dynamic>?;
        if (outputs != null && outputs.isNotEmpty) return outputs;
      }
    }
    throw TimeoutException('Timed out waiting for ComfyUI job $promptId.');
  }

  static Map<String, dynamic> _defaultComfyImageWorkflow({
    required String prompt,
    required String negativePrompt,
    required String checkpoint,
    required int width,
    required int height,
    required int steps,
    required double cfg,
    required int seed,
  }) {
    return {
      '3': {
        'class_type': 'KSampler',
        'inputs': {
          'seed': seed,
          'steps': steps,
          'cfg': cfg,
          'sampler_name': 'euler',
          'scheduler': 'normal',
          'denoise': 1.0,
          'model': ['4', 0],
          'positive': ['6', 0],
          'negative': ['7', 0],
          'latent_image': ['5', 0],
        },
      },
      '4': {
        'class_type': 'CheckpointLoaderSimple',
        'inputs': {
          'ckpt_name':
              checkpoint.isEmpty ? 'v1-5-pruned-emaonly.safetensors' : checkpoint,
        },
      },
      '5': {
        'class_type': 'EmptyLatentImage',
        'inputs': {'width': width, 'height': height, 'batch_size': 1},
      },
      '6': {
        'class_type': 'CLIPTextEncode',
        'inputs': {'text': prompt, 'clip': ['4', 1]},
      },
      '7': {
        'class_type': 'CLIPTextEncode',
        'inputs': {'text': negativePrompt, 'clip': ['4', 1]},
      },
      '8': {
        'class_type': 'VAEDecode',
        'inputs': {'samples': ['3', 0], 'vae': ['4', 2]},
      },
      '9': {
        'class_type': 'SaveImage',
        'inputs': {'filename_prefix': 'NEXORA', 'images': ['8', 0]},
      },
    };
  }
}
