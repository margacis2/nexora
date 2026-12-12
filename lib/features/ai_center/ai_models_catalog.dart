import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'gguf_parser.dart';

enum ModelCompatibilityLevel {
  supported('Supported'),
  experimental('Experimental'),
  unsupported('Not supported');

  const ModelCompatibilityLevel(this.label);
  final String label;
}

class ModelCompatibilityReport {
  const ModelCompatibilityReport({
    required this.level,
    required this.reasons,
    required this.canSkipWarning,
    required this.estimatedKvCacheBytes,
    required this.recommendedAction,
  });

  final ModelCompatibilityLevel level;
  final List<String> reasons;
  final bool canSkipWarning;
  final int estimatedKvCacheBytes;
  final String recommendedAction;
}

class ImportedModelResult {
  const ImportedModelResult({
    required this.name,
    required this.filePath,
    required this.format,
    required this.sizeBytes,
    required this.estimatedRamBytes,
    required this.quantization,
    required this.sha256Hex,
    this.architecture = 'unknown',
    this.ggufHeader,
  });

  final String name;
  final String filePath;
  final String format; // 'gguf' | 'onnx'
  final int sizeBytes;
  final int estimatedRamBytes;
  final String quantization;
  final String sha256Hex;
  final String architecture;
  final GgufHeaderInfo? ggufHeader;
}

class AiModelsCatalogHelper {
  const AiModelsCatalogHelper._();

  static const Set<String> blockedExecutableExtensions = {
    '.exe',
    '.dll',
    '.so',
    '.apk',
    '.sh',
    '.bat',
    '.cmd',
    '.jar',
  };

  /// Estimates KV cache RAM overhead from context length + model size.
  static int estimateKvCacheBytes({
    required int modelSizeBytes,
    required int contextLength,
  }) {
    final ctxFactor = (contextLength / 2048.0).clamp(0.5, 16.0);
    // Conservative mobile estimate (~128 MB per 2k ctx for 1-3B models, scaled gently).
    final base = modelSizeBytes > 1500 * 1024 * 1024 ? 220 : 128;
    return (base * 1024 * 1024 * ctxFactor).round();
  }

  static ModelCompatibilityReport evaluateCompatibility({
    required String format,
    required int modelSizeBytes,
    required int estimatedRamBytes,
    required int contextLength,
    required bool isArm64Android,
    required bool nativeLlamaAvailable,
    required int deviceTotalRamBytes,
    required int deviceAvailRamBytes,
    required int? availableStorageBytes,
    String? notesOrFileName,
  }) {
    final reasons = <String>[];
    final lowerName = (notesOrFileName ?? '').toLowerCase();
    final lowerFmt = format.toLowerCase();
    final kvBytes = estimateKvCacheBytes(
      modelSizeBytes: modelSizeBytes,
      contextLength: contextLength,
    );
    final totalNeededRam = estimatedRamBytes + kvBytes;

    // 1. Hard backend / format incompatibilities (cannot skip safely).
    if (lowerName.contains('cuda') ||
        lowerName.contains('tensorrt') ||
        lowerName.contains('.safetensors') ||
        lowerName.contains('.ckpt')) {
      return ModelCompatibilityReport(
        level: ModelCompatibilityLevel.unsupported,
        reasons: [
          'This model format/build requires a CUDA or PyTorch/Safetensors desktop backend. Your current Android runtime does not support it.',
        ],
        canSkipWarning: false,
        estimatedKvCacheBytes: kvBytes,
        recommendedAction:
            'Use a quantized GGUF (Q4_K_M / Q4_0) model or connect a desktop server via My Server.',
      );
    }

    if (lowerFmt == 'onnx') {
      return ModelCompatibilityReport(
        level: ModelCompatibilityLevel.unsupported,
        reasons: [
          'ONNX model imported/detected, but no on-device ONNX Runtime execution provider is bundled in the core APK yet.',
        ],
        canSkipWarning: false,
        estimatedKvCacheBytes: kvBytes,
        recommendedAction:
            'Use a GGUF model for local llama.cpp CPU inference, or run ONNX models on My Server.',
      );
    }

    final isGguf = lowerFmt == 'gguf' ||
        lowerFmt.startsWith('gguf_') ||
        lowerName.endsWith('.gguf');
    if (!isGguf) {
      return ModelCompatibilityReport(
        level: ModelCompatibilityLevel.unsupported,
        reasons: ['Unsupported model format "$format". Local runtime supports GGUF.'],
        canSkipWarning: false,
        estimatedKvCacheBytes: kvBytes,
        recommendedAction: 'Import or download a .gguf model file.',
      );
    }

    if (!isArm64Android || !nativeLlamaAvailable) {
      return ModelCompatibilityReport(
        level: ModelCompatibilityLevel.unsupported,
        reasons: [
          if (!isArm64Android)
            'On-device llama.cpp FFI requires Android arm64-v8a.'
          else
            'Native GGUF library (libnexora_llama.so) is not loaded on this device.',
        ],
        canSkipWarning: false,
        estimatedKvCacheBytes: kvBytes,
        recommendedAction:
            'Open Connections → Runtime Diagnostics to repair/verify libnexora_llama.so, or use My Server / Cloud API.',
      );
    }

    // 2. Soft resource checks (Experimental — user may explicitly continue with warning).
    var isExperimental = false;
    if (availableStorageBytes != null &&
        availableStorageBytes > 0 &&
        availableStorageBytes < modelSizeBytes + 256 * 1024 * 1024) {
      isExperimental = true;
      reasons.add(
        'Low free storage (${(availableStorageBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB free).',
      );
    }

    if (deviceTotalRamBytes > 0 && totalNeededRam > deviceTotalRamBytes * 0.80) {
      isExperimental = true;
      reasons.add(
        'Model + ${contextLength}ctx KV cache (~${(totalNeededRam / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB) exceeds 80% of total RAM.',
      );
    } else if (deviceAvailRamBytes > 0 && totalNeededRam > deviceAvailRamBytes) {
      isExperimental = true;
      reasons.add(
        'Requires ~${(totalNeededRam / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB RAM, while currently free RAM is ${(deviceAvailRamBytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB.',
      );
    }

    if (reasons.isNotEmpty || isExperimental) {
      return ModelCompatibilityReport(
        level: ModelCompatibilityLevel.experimental,
        reasons: reasons,
        canSkipWarning: true,
        estimatedKvCacheBytes: kvBytes,
        recommendedAction:
            'Try a smaller Q4_K_M model (0.5B–1.5B), lower context length, or connect a Termux/LAN server.',
      );
    }

    return ModelCompatibilityReport(
      level: ModelCompatibilityLevel.supported,
      reasons: const ['Compatible with Android arm64-v8a CPU & available RAM.'],
      canSkipWarning: true,
      estimatedKvCacheBytes: kvBytes,
      recommendedAction: 'Ready for offline on-device inference.',
    );
  }

  /// Validates and copies a user-selected `.gguf` (or `.onnx`) model into NEXORA's
  /// managed `ai_models/` directory without modifying the original file.
  static Future<ImportedModelResult> importModelFile({
    required String sourcePath,
    void Function(int copied, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final src = File(sourcePath);
    if (!await src.exists()) {
      throw const FileSystemException('Selected model file does not exist.');
    }

    final ext = p.extension(sourcePath).toLowerCase();
    if (blockedExecutableExtensions.contains(ext)) {
      throw FormatException(
        'Blocked executable/binary file "$ext". Only supported AI model files (.gguf, .onnx) can be imported.',
      );
    }
    if (ext != '.gguf' && ext != '.onnx') {
      throw FormatException(
        'Unsupported file extension "$ext". Supported formats: .gguf (on-device) or .onnx.',
      );
    }

    final totalBytes = await src.length();
    if (totalBytes < 1024) {
      throw const FormatException('Model file is too small or empty.');
    }

    GgufHeaderInfo? ggufInfo;
    if (ext == '.gguf') {
      // Validate magic header & metadata BEFORE copying gigabytes.
      ggufInfo = await GgufParser.inspectFile(sourcePath);
    }

    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'ai_models'));
    if (!await dir.exists()) await dir.create(recursive: true);

    final baseName = p.basename(sourcePath).replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final target = File(p.join(dir.path, baseName));
    final part = File('${target.path}.part');
    if (await part.exists()) await part.delete();

    final digestSink = AccumulatorSink<Digest>();
    final hasher = sha256.startChunkedConversion(digestSink);
    final out = part.openWrite();
    var copied = 0;

    try {
      await for (final chunk in src.openRead()) {
        if (isCancelled != null && isCancelled()) {
          throw StateError('Import cancelled by user.');
        }
        out.add(chunk);
        hasher.add(chunk);
        copied += chunk.length;
        onProgress?.call(copied, totalBytes);
      }
      await out.flush();
    } catch (_) {
      await out.close();
      if (await part.exists()) await part.delete();
      rethrow;
    }
    await out.close();
    hasher.close();
    final shaHex = digestSink.events.single.toString();

    if (await target.exists()) await target.delete();
    await part.rename(target.path);

    if (ext == '.gguf' && ggufInfo != null) {
      return ImportedModelResult(
        name: ggufInfo.modelName.isNotEmpty ? ggufInfo.modelName : p.basenameWithoutExtension(baseName),
        filePath: target.path,
        format: 'gguf',
        sizeBytes: totalBytes,
        estimatedRamBytes: ggufInfo.estimateRamBytes(),
        quantization: ggufInfo.quantization,
        sha256Hex: shaHex,
        architecture: ggufInfo.architecture,
        ggufHeader: ggufInfo,
      );
    }

    return ImportedModelResult(
      name: p.basenameWithoutExtension(baseName),
      filePath: target.path,
      format: 'onnx',
      sizeBytes: totalBytes,
      estimatedRamBytes: (totalBytes * 1.4).round(),
      quantization: 'ONNX',
      sha256Hex: shaHex,
    );
  }
}

class AccumulatorSink<T> implements Sink<T> {
  final List<T> events = <T>[];
  @override
  void add(T event) => events.add(event);
  @override
  void close() {}
}
