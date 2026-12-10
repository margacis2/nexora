import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Packages prebuilt optional native runtime binaries (kept out of core APK)
/// and updates `assets/registry/module_packs.json` with verified SHA-256 hashes.
Future<void> main() async {
  final soFile =
      File('native/llama_bridge/prebuilt/arm64-v8a/libnexora_llama.so');
  if (!soFile.existsSync()) {
    stderr.writeln('Missing ${soFile.path}. Build native/llama_bridge first.');
    exitCode = 1;
    return;
  }
  final distDir = Directory('build/module_packs')..createSync(recursive: true);
  final outSo = File('${distDir.path}/nexora-llama-arm64-v8a.so');
  soFile.copySync(outSo.path);

  final bytes = outSo.readAsBytesSync();
  final digest = sha256.convert(bytes).toString();
  final manifest = {
    'schemaVersion': 1,
    'packs': [
      {
        'id': 'llama-cpp-arm64-v8a',
        'name': 'Local GGUF Runtime (llama.cpp CPU arm64-v8a)',
        'abi': 'arm64-v8a',
        'version': '1.0.0',
        'fileName': 'libnexora_llama.so',
        'downloadUrl':
            'https://github.com/margacis2/nexora-miniapps/releases/download/native-modules-v1/nexora-llama-arm64-v8a.so',
        'sha256': digest,
        'sizeBytes': bytes.length,
        'license': 'MIT',
      },
    ],
  };

  File('assets/registry/module_packs.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
  );
  stdout.writeln(
    'Packaged ${outSo.path} (${bytes.length} bytes, sha256=$digest)',
  );
}
