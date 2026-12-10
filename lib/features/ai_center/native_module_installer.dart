import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Descriptor for an optional downloadable native runtime module pack kept out
/// of the core NEXORA APK to minimize installation size.
class OptionalModulePack {
  const OptionalModulePack({
    required this.id,
    required this.name,
    required this.abi,
    required this.version,
    required this.fileName,
    required this.downloadUrl,
    required this.sha256,
    required this.sizeBytes,
    required this.license,
  });

  final String id;
  final String name;
  final String abi;
  final String version;
  final String fileName;
  final String downloadUrl;
  final String sha256;
  final int sizeBytes;
  final String license;

  factory OptionalModulePack.fromJson(Map<String, dynamic> json) {
    return OptionalModulePack(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      abi: (json['abi'] as String?) ?? 'arm64-v8a',
      version: (json['version'] as String?) ?? '1.0.0',
      fileName: (json['fileName'] as String?) ?? 'libnexora_llama.so',
      downloadUrl: (json['downloadUrl'] as String?) ?? '',
      sha256: ((json['sha256'] as String?) ?? '').toLowerCase(),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      license: (json['license'] as String?) ?? 'MIT',
    );
  }
}

/// Manages optional native runtime modules (`libnexora_llama.so`) stored under
/// `<appSupport>/native_modules/arm64-v8a/` with mandatory SHA-256 verification.
class NativeModuleInstaller {
  NativeModuleInstaller({
    Dio? dio,
    Future<Directory> Function()? supportDirProvider,
  })  : _dio = dio ?? Dio(),
        _supportDirProvider =
            supportDirProvider ?? getApplicationSupportDirectory;

  final Dio _dio;
  final Future<Directory> Function() _supportDirProvider;

  static const String llamaPackId = 'llama-cpp-arm64-v8a';
  static const String bundledRegistryAsset = 'assets/registry/module_packs.json';

  static Future<OptionalModulePack?> loadBundledLlamaPack() async {
    try {
      final raw = await rootBundle.loadString(bundledRegistryAsset);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final list = (map['packs'] as List<dynamic>?) ?? const [];
      for (final item in list) {
        if (item is Map<String, dynamic> && item['id'] == llamaPackId) {
          return OptionalModulePack.fromJson(item);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<File> _targetFile({String abi = 'arm64-v8a'}) async {
    final root = await _supportDirProvider();
    return File(p.join(root.path, 'native_modules', abi, 'libnexora_llama.so'));
  }

  Future<String?> getInstalledPath({String abi = 'arm64-v8a'}) async {
    final target = await _targetFile(abi: abi);
    return await target.exists() ? target.path : null;
  }

  Future<int> getInstalledSizeBytes({String abi = 'arm64-v8a'}) async {
    final target = await _targetFile(abi: abi);
    return await target.exists() ? await target.length() : 0;
  }

  /// Downloads [pack] to a temporary `.part` file, verifies SHA-256 strictly,
  /// and atomically installs it into `native_modules/<abi>/libnexora_llama.so`.
  Future<File> downloadAndInstall(
    OptionalModulePack pack, {
    String? customUrl,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final url = (customUrl != null && customUrl.trim().isNotEmpty)
        ? customUrl.trim()
        : pack.downloadUrl;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      throw const FormatException('Module pack downloads require an HTTPS URL.');
    }

    final target = await _targetFile(abi: pack.abi);
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    if (await part.exists()) await part.delete();

    await _dio.download(
      url,
      part.path,
      cancelToken: cancelToken,
      onReceiveProgress: onProgress,
    );

    try {
      await _verifyDigestOrThrow(part, pack.sha256);
      if (await target.exists()) await target.delete();
      return await part.rename(target.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  /// Installs a locally sourced `libnexora_llama.so` (sideloaded module pack),
  /// optionally enforcing [expectedSha256] when provided.
  Future<File> installLocalFile(
    String sourcePath, {
    String abi = 'arm64-v8a',
    String? expectedSha256,
  }) async {
    final src = File(sourcePath);
    if (!await src.exists()) {
      throw FileSystemException('Module file not found', sourcePath);
    }
    if (expectedSha256 != null && expectedSha256.trim().isNotEmpty) {
      await _verifyDigestOrThrow(src, expectedSha256);
    }
    final target = await _targetFile(abi: abi);
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    if (await part.exists()) await part.delete();
    await src.copy(part.path);
    if (await target.exists()) await target.delete();
    return part.rename(target.path);
  }

  Future<void> uninstall({String abi = 'arm64-v8a'}) async {
    final target = await _targetFile(abi: abi);
    if (await target.exists()) {
      await target.delete();
    }
  }

  static Future<String> computeFileSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase();
  }

  static Future<void> _verifyDigestOrThrow(
    File file,
    String expectedSha256,
  ) async {
    final normalized = expectedSha256.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw const FormatException('Missing expected SHA-256 digest.');
    }
    final actual = await computeFileSha256(file);
    if (actual != normalized) {
      throw FormatException(
        'SHA-256 verification failed: expected $normalized, got $actual',
      );
    }
  }
}
