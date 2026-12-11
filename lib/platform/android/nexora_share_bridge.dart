import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SharePeer {
  const SharePeer({
    required this.name,
    required this.host,
    required this.port,
  });

  final String name;
  final String host;
  final int port;
}

class ShareTransferProgress {
  const ShareTransferProgress({
    required this.fileName,
    required this.sent,
    required this.total,
    required this.bps,
  });

  final String fileName;
  final int sent;
  final int total;
  final int bps;
}

class ReceivedShareFile {
  const ReceivedShareFile({
    required this.fileName,
    required this.path,
    required this.size,
    required this.sha256,
  });

  final String fileName;
  final String path;
  final int size;
  final String sha256;
}

class NexoraShareBridge {
  NexoraShareBridge._() {
    _channel.setMethodCallHandler(_onCall);
  }

  static final NexoraShareBridge instance = NexoraShareBridge._();
  static const MethodChannel _channel = MethodChannel('com.nexora.app/share');

  void Function(SharePeer peer)? onPeerFound;
  void Function(String name)? onPeerLost;
  void Function(ShareTransferProgress progress)? onProgress;
  void Function(ReceivedShareFile file)? onFileReceived;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<dynamic> _onCall(MethodCall call) async {
    final args = call.arguments as Map<dynamic, dynamic>? ?? const {};
    switch (call.method) {
      case 'onPeerFound':
        onPeerFound?.call(
          SharePeer(
            name: (args['name'] as String?) ?? 'NEXORA Device',
            host: (args['host'] as String?) ?? '',
            port: (args['port'] as num?)?.toInt() ?? 0,
          ),
        );
        return null;
      case 'onPeerLost':
        onPeerLost?.call((args['name'] as String?) ?? '');
        return null;
      case 'onTransferProgress':
        onProgress?.call(
          ShareTransferProgress(
            fileName: (args['fileName'] as String?) ?? '',
            sent: (args['sent'] as num?)?.toInt() ?? 0,
            total: (args['total'] as num?)?.toInt() ?? 0,
            bps: (args['bps'] as num?)?.toInt() ?? 0,
          ),
        );
        return null;
      case 'onFileReceived':
        onFileReceived?.call(
          ReceivedShareFile(
            fileName: (args['fileName'] as String?) ?? '',
            path: (args['path'] as String?) ?? '',
            size: (args['size'] as num?)?.toInt() ?? 0,
            sha256: (args['sha256'] as String?) ?? '',
          ),
        );
        return null;
      default:
        return null;
    }
  }

  Future<int?> startReceiver({
    required String deviceName,
    required String pairingCode,
  }) async {
    if (!_isAndroid) return null;
    return _channel.invokeMethod<int>('startReceiver', {
      'deviceName': deviceName,
      'pairingCode': pairingCode,
    });
  }

  Future<void> stopReceiver() async {
    if (!_isAndroid) return;
    await _channel.invokeMethod<bool>('stopReceiver');
  }

  Future<void> startDiscovery() async {
    if (!_isAndroid) return;
    await _channel.invokeMethod<bool>('startDiscovery');
  }

  Future<void> stopDiscovery() async {
    if (!_isAndroid) return;
    await _channel.invokeMethod<bool>('stopDiscovery');
  }

  Future<Map<String, dynamic>?> sendFile({
    required String host,
    required int port,
    required String filePath,
    required String pairingCode,
  }) async {
    if (!_isAndroid) return null;
    final res = await _channel.invokeMapMethod<String, dynamic>('sendFile', {
      'host': host,
      'port': port,
      'filePath': filePath,
      'pairingCode': pairingCode,
    });
    return res;
  }
}
