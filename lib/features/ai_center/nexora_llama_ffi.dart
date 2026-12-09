import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef _AllocNative = Pointer<Uint8> Function(Size size);
typedef _AllocDart = Pointer<Uint8> Function(int size);
typedef _FreePtrNative = Void Function(Pointer<Void> ptr);
typedef _FreePtrDart = void Function(Pointer<Void> ptr);

typedef _OpenNative = Pointer<Void> Function(
  Pointer<Uint8> modelPath,
  Int32 nCtx,
  Int32 nThreads,
  Pointer<Uint8> errBuf,
  Int32 errLen,
);
typedef _OpenDart = Pointer<Void> Function(
  Pointer<Uint8> modelPath,
  int nCtx,
  int nThreads,
  Pointer<Uint8> errBuf,
  int errLen,
);

typedef _AbortNative = Void Function(Pointer<Void> handle);
typedef _AbortDart = void Function(Pointer<Void> handle);

typedef _TokenCbNative = Void Function(
  Pointer<Uint8> tokenUtf8,
  Pointer<Void> userData,
);

typedef _GenerateNative = Int32 Function(
  Pointer<Void> handle,
  Pointer<Uint8> prompt,
  Int32 maxTokens,
  Float temp,
  Pointer<NativeFunction<_TokenCbNative>> cb,
  Pointer<Void> userData,
  Pointer<Uint8> errBuf,
  Int32 errLen,
);
typedef _GenerateDart = int Function(
  Pointer<Void> handle,
  Pointer<Uint8> prompt,
  int maxTokens,
  double temp,
  Pointer<NativeFunction<_TokenCbNative>> cb,
  Pointer<Void> userData,
  Pointer<Uint8> errBuf,
  int errLen,
);

typedef _CloseNative = Void Function(Pointer<Void> handle);
typedef _CloseDart = void Function(Pointer<Void> handle);

/// Isolate-backed FFI bridge over bundled/optional `libnexora_llama.so`.
///
/// Runs model loading and token generation strictly on a background isolate so
/// the UI stays responsive, streaming tokens incrementally via [Stream].
class NexoraLlamaFfiEngine {
  static DynamicLibrary? _tryOpenLibrary({String? overridePath}) {
    if (overridePath != null && File(overridePath).existsSync()) {
      return DynamicLibrary.open(overridePath);
    }
    if (Platform.isAndroid) {
      try {
        return DynamicLibrary.open('libnexora_llama.so');
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static Future<String?> findOptionalModulePath() async {
    try {
      final root = await getApplicationSupportDirectory();
      final candidate = File(
        p.join(root.path, 'native_modules', 'arm64-v8a', 'libnexora_llama.so'),
      );
      if (await candidate.exists()) return candidate.path;
    } catch (_) {}
    return null;
  }

  static bool isNativeAvailable({String? optionalModulePath}) =>
      _tryOpenLibrary(overridePath: optionalModulePath) != null;

  static int? _activeHandleAddress;
  static String? _activeLibOverride;

  /// Requests clean cooperative stop of any in-flight native generation.
  static void requestStop() {
    final addr = _activeHandleAddress;
    if (addr == null || addr == 0) return;
    final lib = _tryOpenLibrary(overridePath: _activeLibOverride);
    if (lib == null) return;
    try {
      final abortFn =
          lib.lookupFunction<_AbortNative, _AbortDart>('nexora_llama_request_abort');
      abortFn(Pointer<Void>.fromAddress(addr));
    } catch (_) {}
  }

  /// Generates streaming tokens for [formattedPrompt] in a dedicated isolate.
  static Stream<String> streamGenerate({
    required String modelPath,
    required String formattedPrompt,
    int contextLength = 2048,
    int threads = 4,
    int maxTokens = 512,
    double temperature = 0.7,
    String? optionalModulePath,
  }) async* {
    _activeLibOverride = optionalModulePath;
    final rxPort = ReceivePort();
    await Isolate.spawn(_workerMain, (
      sendPort: rxPort.sendPort,
      modelPath: modelPath,
      formattedPrompt: formattedPrompt,
      contextLength: contextLength,
      threads: threads,
      maxTokens: maxTokens,
      temperature: temperature,
      optionalModulePath: optionalModulePath,
    ));

    await for (final msg in rxPort) {
      if (msg is Map) {
        final type = msg['type'];
        if (type == 'handle') {
          _activeHandleAddress = (msg['addr'] as num?)?.toInt();
        } else if (type == 'token') {
          yield (msg['text'] as String?) ?? '';
        } else if (type == 'error') {
          _activeHandleAddress = null;
          rxPort.close();
          throw StateError((msg['message'] as String?) ?? 'llama.cpp error');
        } else if (type == 'done') {
          _activeHandleAddress = null;
          rxPort.close();
          break;
        }
      }
    }
  }

  static SendPort? _workerActiveSendPort;

  static void _onNativeToken(Pointer<Uint8> tokenPtr, Pointer<Void> _) {
    if (tokenPtr == nullptr) return;
    var len = 0;
    while (tokenPtr[len] != 0 && len < 512) {
      len++;
    }
    if (len > 0) {
      final piece = utf8.decode(
        tokenPtr.asTypedList(len),
        allowMalformed: true,
      );
      _workerActiveSendPort?.send({'type': 'token', 'text': piece});
    }
  }

  static void _workerMain(
    ({
      SendPort sendPort,
      String modelPath,
      String formattedPrompt,
      int contextLength,
      int threads,
      int maxTokens,
      double temperature,
      String? optionalModulePath,
    }) args,
  ) {
    final sp = args.sendPort;
    final lib = _tryOpenLibrary(overridePath: args.optionalModulePath);
    if (lib == null) {
      sp.send({
        'type': 'error',
        'message':
            'Native GGUF library (libnexora_llama.so) is not loaded on this platform/ABI. '
                'Use Android arm64-v8a or connect an Ollama/llama.cpp server.',
      });
      return;
    }

    final allocFn = lib.lookupFunction<_AllocNative, _AllocDart>('nexora_alloc');
    final freeFn =
        lib.lookupFunction<_FreePtrNative, _FreePtrDart>('nexora_free_ptr');
    final openFn =
        lib.lookupFunction<_OpenNative, _OpenDart>('nexora_llama_open');
    final genFn =
        lib.lookupFunction<_GenerateNative, _GenerateDart>('nexora_llama_generate');
    final closeFn =
        lib.lookupFunction<_CloseNative, _CloseDart>('nexora_llama_close');

    Pointer<Uint8> allocCString(String str) {
      final bytes = utf8.encode(str);
      final ptr = allocFn(bytes.length + 1);
      final list = ptr.asTypedList(bytes.length + 1);
      list.setRange(0, bytes.length, bytes);
      list[bytes.length] = 0;
      return ptr;
    }

    String readCString(Pointer<Uint8> ptr) {
      var len = 0;
      while (ptr[len] != 0 && len < 1024) {
        len++;
      }
      return utf8.decode(ptr.asTypedList(len), allowMalformed: true);
    }

    final pathPtr = allocCString(args.modelPath);
    final promptPtr = allocCString(args.formattedPrompt);
    final errBuf = allocFn(1024);
    errBuf[0] = 0;

    Pointer<Void> handle = nullptr;
    try {
      handle = openFn(
        pathPtr,
        args.contextLength,
        args.threads,
        errBuf,
        1024,
      );
      if (handle == nullptr) {
        final msg = readCString(errBuf);
        sp.send({
          'type': 'error',
          'message': msg.isEmpty ? 'Failed to load GGUF model.' : msg,
        });
        return;
      }

      sp.send({'type': 'handle', 'addr': handle.address});
      _workerActiveSendPort = sp;
      final cbPtr = Pointer.fromFunction<_TokenCbNative>(_onNativeToken);

      final genCount = genFn(
        handle,
        promptPtr,
        args.maxTokens,
        args.temperature,
        cbPtr,
        nullptr,
        errBuf,
        1024,
      );
      if (genCount < 0) {
        final msg = readCString(errBuf);
        sp.send({
          'type': 'error',
          'message': msg.isEmpty ? 'Generation failed.' : msg,
        });
        return;
      }
      sp.send({'type': 'done', 'tokens': genCount});
    } finally {
      _workerActiveSendPort = null;
      if (handle != nullptr) closeFn(handle);
      freeFn(pathPtr.cast());
      freeFn(promptPtr.cast());
      freeFn(errBuf.cast());
    }
  }
}
