import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'gguf_parser.dart';
import 'nexora_llama_ffi.dart';

class AiChatMessage {
  const AiChatMessage({
    required this.role,
    required this.text,
    this.attachmentName,
    this.attachmentPreview,
    required this.timestamp,
  });

  final String role; // 'user' | 'assistant' | 'error'
  final String text;
  final String? attachmentName;
  final String? attachmentPreview;
  final DateTime timestamp;

  AiChatMessage copyWith({String? text}) => AiChatMessage(
        role: role,
        text: text ?? this.text,
        attachmentName: attachmentName,
        attachmentPreview: attachmentPreview,
        timestamp: timestamp,
      );

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': text,
        'attachmentName': attachmentName,
        'attachmentPreview': attachmentPreview,
        'timestamp': timestamp.toUtc().toIso8601String(),
      };

  factory AiChatMessage.fromJson(Map<String, dynamic> m) => AiChatMessage(
        role: (m['role'] as String?) ?? 'user',
        text: (m['text'] as String?) ?? '',
        attachmentName: m['attachmentName'] as String?,
        attachmentPreview: m['attachmentPreview'] as String?,
        timestamp: DateTime.tryParse((m['timestamp'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );
}

class AiConversation {
  const AiConversation({
    required this.id,
    required this.title,
    this.systemPrompt = 'You are a helpful, concise assistant inside NEXORA.',
    this.providerId,
    this.localModelId,
    this.messages = const [],
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String systemPrompt;
  final String? providerId;
  final String? localModelId;
  final List<AiChatMessage> messages;
  final DateTime updatedAt;

  AiConversation copyWith({
    String? title,
    String? systemPrompt,
    String? providerId,
    bool clearProviderId = false,
    String? localModelId,
    bool clearLocalModelId = false,
    List<AiChatMessage>? messages,
    DateTime? updatedAt,
  }) =>
      AiConversation(
        id: id,
        title: title ?? this.title,
        systemPrompt: systemPrompt ?? this.systemPrompt,
        providerId: clearProviderId ? null : (providerId ?? this.providerId),
        localModelId:
            clearLocalModelId ? null : (localModelId ?? this.localModelId),
        messages: messages ?? this.messages,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'systemPrompt': systemPrompt,
        'providerId': providerId,
        'localModelId': localModelId,
        'messages': messages.map((m) => m.toJson()).toList(growable: false),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory AiConversation.fromJson(Map<String, dynamic> m) => AiConversation(
        id: (m['id'] as String?) ?? 'conv_1',
        title: (m['title'] as String?) ?? 'New Chat',
        systemPrompt: (m['systemPrompt'] as String?) ??
            'You are a helpful, concise assistant inside NEXORA.',
        providerId: m['providerId'] as String?,
        localModelId: m['localModelId'] as String?,
        messages: (m['messages'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AiChatMessage.fromJson)
            .toList(growable: false),
        updatedAt: DateTime.tryParse((m['updatedAt'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );
}

/// Multi-provider streaming inference, model discovery, resumable GGUF download,
/// and conversation persistence engine for Section 10 AI Center.
class AiChatEngine {
  const AiChatEngine._();

  static Future<Directory> _chatsDir() async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'ai_chats'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<List<AiConversation>> loadConversations() async {
    try {
      final dir = await _chatsDir();
      final out = <AiConversation>[];
      for (final ent in dir.listSync()) {
        if (ent is File && ent.path.endsWith('.json')) {
          try {
            final map =
                jsonDecode(await ent.readAsString()) as Map<String, dynamic>;
            out.add(AiConversation.fromJson(map));
          } catch (_) {}
        }
      }
      out.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return out;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveConversation(AiConversation conv) async {
    final dir = await _chatsDir();
    final f = File(p.join(dir.path, '${conv.id}.json'));
    await f.writeAsString(jsonEncode(conv.toJson()), flush: true);
  }

  static Future<void> deleteConversation(String id) async {
    final dir = await _chatsDir();
    final f = File(p.join(dir.path, '$id.json'));
    if (await f.exists()) await f.delete();
  }

  static Future<List<String>> fetchAvailableModels({
    required String kind,
    required String baseUrl,
    String? apiKey,
    Dio? dio,
  }) async {
    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
          ),
        );
    final base = baseUrl.replaceFirst(RegExp(r'/+$'), '');
    try {
      if (kind == 'local_ollama') {
        final res = await client.get<dynamic>('$base/api/tags');
        final map = res.data as Map<String, dynamic>;
        final models = map['models'] as List<dynamic>? ?? const [];
        return models
            .whereType<Map<String, dynamic>>()
            .map((m) => (m['name'] as String?) ?? '')
            .where((s) => s.isNotEmpty)
            .toList(growable: false);
      }
      if (kind == 'cloud_gemini') {
        final res = await client.get<dynamic>(
          '$base/models',
          queryParameters: {
            if (apiKey != null && apiKey.isNotEmpty) 'key': apiKey,
          },
        );
        final map = res.data as Map<String, dynamic>;
        final models = map['models'] as List<dynamic>? ?? const [];
        return models
            .whereType<Map<String, dynamic>>()
            .where((m) {
              final methods = (m['supportedGenerationMethods'] as List<dynamic>?)
                      ?.cast<String>() ??
                  const [];
              return methods.isEmpty || methods.contains('generateContent');
            })
            .map((m) => ((m['name'] as String?) ?? '').replaceFirst('models/', ''))
            .where((s) => s.isNotEmpty)
            .take(40)
            .toList(growable: false);
      }
      if (kind == 'cloud_anthropic') {
        final res = await client.get<dynamic>(
          '$base/models',
          options: Options(
            headers: {
              if (apiKey != null && apiKey.isNotEmpty) 'x-api-key': apiKey,
              'anthropic-version': '2023-06-01',
            },
          ),
        );
        final map = res.data as Map<String, dynamic>;
        final data = map['data'] as List<dynamic>? ?? const [];
        return data
            .whereType<Map<String, dynamic>>()
            .map((m) => (m['id'] as String?) ?? '')
            .where((s) => s.isNotEmpty)
            .toList(growable: false);
      }

      // OpenAI / Groq / DeepSeek / OpenRouter / Mistral / LM Studio / llama-server
      final res = await client.get<dynamic>(
        '$base/models',
        options: Options(
          headers: {
            if (apiKey != null && apiKey.isNotEmpty)
              'Authorization': 'Bearer $apiKey',
          },
        ),
      );
      final map = res.data as Map<String, dynamic>;
      final data = map['data'] as List<dynamic>? ?? const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map((m) => (m['id'] as String?) ?? '')
          .where((s) => s.isNotEmpty)
          .take(60)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  /// Streams incremental text tokens from Cloud API, Local HTTP Server, or on-device GGUF.
  static Stream<String> streamInference({
    required String kind, // cloud_openai | cloud_gemini | cloud_anthropic | local_ollama | local_openai | local_gguf
    required String baseUrlOrPath,
    required String modelName,
    required List<({String role, String content})> messages,
    String systemPrompt = '',
    String? apiKey,
    int nCtx = 2048,
    int nThreads = 4,
    ChatTemplateKind ggufTemplate = ChatTemplateKind.chatMl,
    String? optionalLlamaSoPath,
    CancelToken? cancelToken,
    Dio? dio,
  }) async* {
    if (kind == 'local_gguf') {
      final formatted =
          ggufTemplate.formatPrompt(messages, systemPrompt: systemPrompt);
      yield* NexoraLlamaFfiEngine.streamGenerate(
        modelPath: baseUrlOrPath,
        formattedPrompt: formatted,
        contextLength: nCtx,
        threads: nThreads,
        optionalModulePath: optionalLlamaSoPath,
      );
      return;
    }

    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(minutes: 3),
          ),
        );
    final base = baseUrlOrPath.replaceFirst(RegExp(r'/+$'), '');

    if (kind == 'local_ollama') {
      final ollamaMsgs = <Map<String, String>>[
        if (systemPrompt.trim().isNotEmpty)
          {'role': 'system', 'content': systemPrompt.trim()},
        for (final m in messages) {'role': m.role, 'content': m.content},
      ];
      final resp = await client.post<ResponseBody>(
        '$base/api/chat',
        cancelToken: cancelToken,
        options: Options(responseType: ResponseType.stream),
        data: {
          'model': modelName,
          'messages': ollamaMsgs,
          'stream': true,
        },
      );
      final stream = resp.data!.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in stream) {
        if (line.trim().isEmpty) continue;
        final map = jsonDecode(line) as Map<String, dynamic>;
        final tok =
            (map['message'] as Map<String, dynamic>?)?['content'] as String?;
        if (tok != null && tok.isNotEmpty) yield tok;
      }
      return;
    }

    if (kind == 'cloud_gemini') {
      final contents = <Map<String, dynamic>>[
        for (final m in messages)
          {
            'role': m.role == 'assistant' ? 'model' : 'user',
            'parts': [
              {'text': m.content},
            ],
          },
      ];
      final resp = await client.post<ResponseBody>(
        '$base/models/$modelName:streamGenerateContent',
        cancelToken: cancelToken,
        queryParameters: {
          'alt': 'sse',
          if (apiKey != null && apiKey.isNotEmpty) 'key': apiKey,
        },
        options: Options(responseType: ResponseType.stream),
        data: {
          if (systemPrompt.trim().isNotEmpty)
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt.trim()},
              ],
            },
          'contents': contents,
        },
      );
      final stream = resp.data!.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in stream) {
        if (!line.startsWith('data:')) continue;
        final payload = line.substring(5).trim();
        if (payload.isEmpty || payload == '[DONE]') continue;
        try {
          final map = jsonDecode(payload) as Map<String, dynamic>;
          final cands = map['candidates'] as List<dynamic>? ?? const [];
          final first = cands.firstOrNull as Map<String, dynamic>?;
          final parts = (first?['content'] as Map<String, dynamic>?)?['parts']
              as List<dynamic>?;
          final txt =
              (parts?.firstOrNull as Map<String, dynamic>?)?['text'] as String?;
          if (txt != null && txt.isNotEmpty) yield txt;
        } catch (_) {}
      }
      return;
    }

    if (kind == 'cloud_anthropic') {
      final anthMsgs = <Map<String, String>>[
        for (final m in messages)
          {
            'role': m.role == 'assistant' ? 'assistant' : 'user',
            'content': m.content,
          },
      ];
      final resp = await client.post<ResponseBody>(
        '$base/messages',
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            if (apiKey != null && apiKey.isNotEmpty) 'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'content-type': 'application/json',
          },
        ),
        data: {
          'model': modelName,
          'max_tokens': 2048,
          'stream': true,
          if (systemPrompt.trim().isNotEmpty) 'system': systemPrompt.trim(),
          'messages': anthMsgs,
        },
      );
      final stream = resp.data!.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());
      await for (final line in stream) {
        if (!line.startsWith('data:')) continue;
        final payload = line.substring(5).trim();
        if (payload.isEmpty) continue;
        try {
          final map = jsonDecode(payload) as Map<String, dynamic>;
          if (map['type'] == 'content_block_delta') {
            final txt =
                (map['delta'] as Map<String, dynamic>?)?['text'] as String?;
            if (txt != null && txt.isNotEmpty) yield txt;
          }
        } catch (_) {}
      }
      return;
    }

    // OpenAI-compatible SSE stream (OpenAI, OpenRouter, Groq, DeepSeek, Mistral, LM Studio, llama-server)
    final oaMsgs = <Map<String, String>>[
      if (systemPrompt.trim().isNotEmpty)
        {'role': 'system', 'content': systemPrompt.trim()},
      for (final m in messages) {'role': m.role, 'content': m.content},
    ];
    final resp = await client.post<ResponseBody>(
      '$base/chat/completions',
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          if (apiKey != null && apiKey.isNotEmpty)
            'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
      ),
      data: {
        'model': modelName,
        'messages': oaMsgs,
        'stream': true,
      },
    );
    final stream = resp.data!.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in stream) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload == '[DONE]') break;
      if (payload.isEmpty) continue;
      try {
        final map = jsonDecode(payload) as Map<String, dynamic>;
        final choices = map['choices'] as List<dynamic>? ?? const [];
        final first = choices.firstOrNull as Map<String, dynamic>?;
        final delta =
            (first?['delta'] as Map<String, dynamic>?)?['content'] as String?;
        final fallbackMsg =
            (first?['message'] as Map<String, dynamic>?)?['content'] as String?;
        final tok = delta ?? fallbackMsg;
        if (tok != null && tok.isNotEmpty) yield tok;
      } catch (_) {}
    }
  }

  /// Extracts readable context text from attached `.txt`/`.md`/`.csv`/`.json` or `.pdf`.
  static Future<String> extractAttachmentText(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return '';
    final ext = p.extension(filePath).toLowerCase();
    if (ext == '.pdf') {
      final bytes = await file.readAsBytes();
      final decoded = latin1.decode(bytes);
      final matches = RegExp(r'\(([^()]{2,200})\)').allMatches(decoded);
      final lines = matches
          .map((m) => m.group(1) ?? '')
          .where((s) => RegExp(r'[a-zA-Z0-9]{2,}').hasMatch(s))
          .take(200)
          .join(' ');
      final trimmed = lines.trim();
      if (trimmed.isEmpty) {
        return '[PDF file attached: ${p.basename(filePath)} (${bytes.length} bytes) — scanned/compressed PDF text unavailable offline without OCR.]';
      }
      return trimmed.length > 6000 ? trimmed.substring(0, 6000) : trimmed;
    }
    final raw = await file.readAsString();
    return raw.length > 10000 ? raw.substring(0, 10000) : raw;
  }

  /// Downloads a curated GGUF model using 6x parallel HTTP Range segments
  /// (with per-segment resume) when supported, falling back to single-stream
  /// resumable download, followed by GGUF header + SHA-256 verification.
  static Future<({String path, String sha256Hex, GgufHeaderInfo header})>
      downloadResumableGguf({
    required String url,
    required String fileName,
    String expectedSha256Prefix = '',
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
    Dio? dio,
    int parallelConnections = 6,
  }) async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'ai_models'));
    if (!await dir.exists()) await dir.create(recursive: true);

    final finalFile = File(p.join(dir.path, fileName));
    final partFile = File('${finalFile.path}.part');

    final client = dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(minutes: 10),
          ),
        );

    // Probe server for Content-Length & Accept-Ranges support.
    var totalBytes = 0;
    var supportsRanges = false;
    try {
      final head = await client.head<dynamic>(url, cancelToken: cancelToken);
      totalBytes = int.tryParse(
            head.headers.value(Headers.contentLengthHeader) ?? '',
          ) ??
          0;
      final acceptRanges =
          (head.headers.value('accept-ranges') ?? '').toLowerCase();
      supportsRanges = acceptRanges.contains('bytes') && totalBytes > 0;
    } catch (_) {}

    if (supportsRanges &&
        parallelConnections > 1 &&
        totalBytes > 8 * 1024 * 1024) {
      final segCount = parallelConnections.clamp(2, 8);
      final segSize = (totalBytes / segCount).ceil();
      final segFiles = <File>[];
      final segReceived = List<int>.filled(segCount, 0);
      var lastNotifyMs = 0;

      void notifyProgress({bool force = false}) {
        final now = DateTime.now().millisecondsSinceEpoch;
        if (!force && now - lastNotifyMs < 120) return;
        lastNotifyMs = now;
        final sum = segReceived.fold<int>(0, (a, b) => a + b);
        onProgress(sum, totalBytes);
      }

      final futures = <Future<void>>[];
      for (var i = 0; i < segCount; i++) {
        final start = i * segSize;
        if (start >= totalBytes) break;
        final end =
            (start + segSize - 1) >= totalBytes ? totalBytes - 1 : start + segSize - 1;
        final expectedSegLen = end - start + 1;
        final segFile = File('${finalFile.path}.seg$i');
        segFiles.add(segFile);

        final existing = await segFile.exists() ? await segFile.length() : 0;
        segReceived[i] = existing > expectedSegLen ? expectedSegLen : existing;
        if (existing >= expectedSegLen) continue;

        final rangeStart = start + existing;
        final idx = i;
        futures.add(() async {
          final resp = await client.get<ResponseBody>(
            url,
            cancelToken: cancelToken,
            options: Options(
              responseType: ResponseType.stream,
              headers: {'Range': 'bytes=$rangeStart-$end'},
            ),
          );
          final sink = segFile.openWrite(
            mode: existing > 0 ? FileMode.append : FileMode.write,
          );
          try {
            await for (final chunk in resp.data!.stream) {
              sink.add(chunk);
              segReceived[idx] += chunk.length;
              notifyProgress();
            }
          } finally {
            await sink.flush();
            await sink.close();
          }
        }());
      }

      notifyProgress(force: true);
      await Future.wait(futures);
      notifyProgress(force: true);

      // Merge segments sequentially into partFile.
      if (await partFile.exists()) await partFile.delete();
      final mergedSink = partFile.openWrite();
      try {
        for (final sf in segFiles) {
          await mergedSink.addStream(sf.openRead());
        }
        await mergedSink.flush();
      } finally {
        await mergedSink.close();
      }
      for (final sf in segFiles) {
        if (await sf.exists()) await sf.delete();
      }
    } else {
      // Single-stream resumable fallback.
      final existingLen = await partFile.exists() ? await partFile.length() : 0;
      final resp = await client.get<ResponseBody>(
        url,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            if (existingLen > 0) 'Range': 'bytes=$existingLen-',
          },
        ),
      );

      final status = resp.statusCode ?? 200;
      final resumed = status == 206 && existingLen > 0;
      final contentLen = int.tryParse(
            resp.headers.value(Headers.contentLengthHeader) ?? '',
          ) ??
          0;
      final total = resumed ? existingLen + contentLen : contentLen;

      final sink = partFile.openWrite(
        mode: resumed ? FileMode.append : FileMode.write,
      );
      var received = resumed ? existingLen : 0;
      var lastNotifyMs = 0;

      try {
        await for (final chunk in resp.data!.stream) {
          sink.add(chunk);
          received += chunk.length;
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - lastNotifyMs >= 120) {
            lastNotifyMs = now;
            onProgress(received, total);
          }
        }
        onProgress(received, total);
      } finally {
        await sink.flush();
        await sink.close();
      }
    }

    final header = await GgufParser.inspectFile(partFile.path);
    final digest = await sha256.bind(partFile.openRead()).first;
    final shaHex = digest.toString();
    if (expectedSha256Prefix.isNotEmpty &&
        !shaHex.startsWith(expectedSha256Prefix.toLowerCase())) {
      throw FormatException(
        'SHA-256 verification mismatch: expected prefix $expectedSha256Prefix, got $shaHex',
      );
    }

    if (await finalFile.exists()) await finalFile.delete();
    await partFile.rename(finalFile.path);
    return (path: finalFile.path, sha256Hex: shaHex, header: header);
  }
}
