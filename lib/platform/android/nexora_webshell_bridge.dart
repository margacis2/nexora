import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Flutter bridge for launching and managing the isolated `:web` native
/// `WebShellActivity` (`com.nexora.app/webshell`).
class NexoraWebShellBridge {
  const NexoraWebShellBridge._();

  static const NexoraWebShellBridge instance = NexoraWebShellBridge._();
  static const MethodChannel _channel =
      MethodChannel('com.nexora.app/webshell');

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  /// Launches a validated web-shell manifest in the isolated `:web` process.
  Future<bool> launchWebShell({
    required String appId,
    required String name,
    required String startUrl,
    required List<String> allowedHosts,
    String? accentColor,
    String userAgent = 'mobile',
    Map<String, String> grants = const {},
    int maxWarmShells = 2,
  }) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('launchWebShell', {
        'appId': appId,
        'name': name,
        'startUrl': startUrl,
        'allowedHosts': allowedHosts,
        'accentColor': accentColor,
        'userAgent': userAgent,
        'grants': grants,
        'maxWarmShells': maxWarmShells,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Reads best-effort leading `(N)` unread title badges recorded by `:web` shells.
  Future<Map<String, int>> getUnreadBadges() async {
    if (!_isAndroid) return const {};
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getUnreadBadges');
      if (raw == null) return const {};
      return raw.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0));
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  /// Deletes the isolated `ProfileStore` session & saved state for [appId].
  Future<bool> clearWebShellSession(String appId) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('clearWebShellSession', {
        'appId': appId,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
