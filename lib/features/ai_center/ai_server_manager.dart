import 'package:dio/dio.dart';

import 'ai_chat_engine.dart';

enum ServerScenario {
  termuxSameDevice(
    'Termux (This Phone)',
    'Run llama-server or Ollama in Termux and connect via 127.0.0.1',
    'http://127.0.0.1:8080/v1',
  ),
  otherPhoneLan(
    'Another Phone on Wi-Fi',
    'Connect to llama-server or Ollama running on another phone on LAN',
    'http://192.168.1.100:8080/v1',
  ),
  desktopLan(
    'Laptop / Desktop on Wi-Fi',
    'Connect to Ollama (:11434), LM Studio (:1234), or llama-server (:8080)',
    'http://192.168.1.50:11434',
  ),
  secureRemoteTunnel(
    'Remote Tunnel (HTTPS / VPN)',
    'Connect over Tailscale, WireGuard, or authenticated HTTPS tunnel',
    'https://ai.your-tailnet.ts.net/v1',
  );

  const ServerScenario(this.title, this.subtitle, this.exampleUrl);
  final String title;
  final String subtitle;
  final String exampleUrl;
}

class ServerTestResult {
  const ServerTestResult({
    required this.ok,
    required this.latencyMs,
    this.serverVersion,
    this.models = const [],
    this.error,
  });

  final bool ok;
  final int latencyMs;
  final String? serverVersion;
  final List<String> models;
  final String? error;
}

class AiServerManager {
  const AiServerManager._();

  static const String termuxLlamaCppCommands = '''
# 1. Install build tools & clone llama.cpp
pkg update && pkg upgrade -y
pkg install -y clang cmake ninja git curl
git clone --depth 1 https://github.com/ggml-org/llama.cpp
cd llama.cpp
cmake -B build -G Ninja -DLLAMA_CURL=OFF
cmake --build build --target llama-server -j4

# 2. Download a fast <=4GB GGUF model (example: Qwen2.5 0.5B)
mkdir -p ~/models
curl -L -o ~/models/qwen2.5-0.5b-q4.gguf \\
  https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_k_m.gguf''';

  static const String termuxLocalServeCommand =
      './build/bin/llama-server -m ~/models/qwen2.5-0.5b-q4.gguf --host 127.0.0.1 --port 8080 -t 4 -c 2048';

  static const String termuxLanServeCommand = '''
# Find your Wi-Fi IP first:
ip -4 addr show wlan0 | grep inet
# Start server on LAN (0.0.0.0) so other phones/PCs can connect to http://<YOUR-IP>:8080/v1
./build/bin/llama-server -m ~/models/qwen2.5-0.5b-q4.gguf --host 0.0.0.0 --port 8080 -t 4 -c 2048''';

  static const String termuxOllamaCommands = '''
# Ollama local (same phone):
pkg update && pkg install -y ollama
ollama serve &
ollama pull qwen2.5:0.5b
# Connect NEXORA to: http://127.0.0.1:11434

# Ollama on Wi-Fi LAN (other devices):
OLLAMA_HOST=0.0.0.0:11434 ollama serve''';

  /// Returns true if [rawUrl] uses plain `http://` to a non-local/non-LAN host.
  /// Used to warn before sending prompts or API keys over unencrypted remote HTTP.
  static bool isInsecureRemoteHttp(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'http') return false;
    final host = uri.host.toLowerCase();
    if (host.isEmpty ||
        host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host.endsWith('.local')) {
      return false;
    }
    final parts = host.split('.');
    if (parts.length == 4) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      if (a == 10) return false;
      if (a == 192 && b == 168) return false;
      if (a == 172 && b != null && b >= 16 && b <= 31) return false;
      if (a == 100 && b != null && b >= 64 && b <= 127) {
        // Tailscale / CGNAT tunnel range
        return false;
      }
    }
    return true;
  }

  /// Evaluates whether this device can practically host Termux LLM inference.
  static ({bool supported, String summary}) checkTermuxHostCompatibility({
    required bool isArm64,
    required int totalRamBytes,
  }) {
    final gb = totalRamBytes / (1024 * 1024 * 1024);
    if (!isArm64) {
      return (
        supported: false,
        summary:
            'Non-ARM64 ABI detected. Termux llama-server works best on ARM64 devices; use a LAN desktop server instead.',
      );
    }
    if (totalRamBytes > 0 && gb < 3.5) {
      return (
        supported: true,
        summary:
            'Low RAM (${gb.toStringAsFixed(1)} GB). Stick to 0.5B Q4 models in Termux or offload to a laptop/PC server.',
      );
    }
    return (
      supported: true,
      summary:
          'ARM64 with ${gb > 0 ? "${gb.toStringAsFixed(1)} GB" : "compatible"} RAM. Ready for Termux llama-server or Ollama on 127.0.0.1.',
    );
  }

  static Future<ServerTestResult> testServerConnection({
    required String kind,
    required String baseUrl,
    String? apiKey,
    Duration timeout = const Duration(seconds: 8),
    Dio? dio,
  }) async {
    final cleanBase = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: timeout,
            receiveTimeout: timeout,
          ),
        );
    final sw = Stopwatch()..start();
    try {
      String? version;
      if (kind == 'local_ollama') {
        try {
          final vRes = await client.get<dynamic>('$cleanBase/api/version');
          if (vRes.data is Map<String, dynamic>) {
            version = (vRes.data as Map<String, dynamic>)['version']?.toString();
          }
        } catch (_) {}
      }
      final models = await AiChatEngine.fetchAvailableModels(
        kind: kind,
        baseUrl: cleanBase,
        apiKey: apiKey,
        dio: client,
      );
      sw.stop();
      if (models.isEmpty) {
        // Verify root reachability so we distinguish "empty model list" from "connection refused".
        return ServerTestResult(
          ok: version != null,
          latencyMs: sw.elapsedMilliseconds,
          serverVersion: version,
          models: const [],
          error: version != null
              ? 'Server reachable (v$version), but no models are loaded/pulled yet.'
              : 'Could not discover models at $cleanBase. Verify server is running and port is reachable.',
        );
      }
      return ServerTestResult(
        ok: true,
        latencyMs: sw.elapsedMilliseconds,
        serverVersion: version,
        models: models,
      );
    } catch (e) {
      sw.stop();
      return ServerTestResult(
        ok: false,
        latencyMs: sw.elapsedMilliseconds,
        error: e.toString(),
      );
    }
  }
}
