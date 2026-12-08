import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/logging/nexora_logger.dart';

/// Bridges Flutter to native Android platform capabilities exposed in
/// `MainActivity.kt` (`com.nexora.app/security` and `com.nexora.app/platform`).
class AndroidPlatformBridge {
  const AndroidPlatformBridge();

  static const MethodChannel _securityChannel =
      MethodChannel('com.nexora.app/security');
  static const MethodChannel _platformChannel =
      MethodChannel('com.nexora.app/platform');

  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  /// Checks whether the Android Keystore master AES-256-GCM key is available.
  Future<bool> isKeystoreAvailable() async {
    if (!isAndroid) return false;
    try {
      final result = await _securityChannel.invokeMethod<bool>(
        'isKeystoreAvailable',
      );
      return result ?? false;
    } on PlatformException catch (e) {
      NexoraLogger.warn('SecurityBridge', 'Keystore availability check failed', e);
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Returns device Android security metadata for transparency in Settings.
  Future<Map<String, Object?>> getSecurityMetadata() async {
    if (!isAndroid) {
      return const {
        'keystoreBacked': false,
        'apiLevel': 0,
        'securityPatch': 'non-android',
        'hardwareBackedExpected': false,
      };
    }
    try {
      final res = await _securityChannel.invokeMapMethod<String, Object?>(
        'getSecurityMetadata',
      );
      return res ?? const {};
    } on PlatformException catch (e) {
      NexoraLogger.warn('SecurityBridge', 'Failed reading metadata', e);
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  /// Encrypts [plaintext] using the Android Keystore AES-256-GCM key.
  Future<String?> encryptWithKeystore(String plaintext) async {
    if (!isAndroid) return null;
    try {
      return await _securityChannel.invokeMethod<String>(
        'encryptWithKeystore',
        {'plaintext': plaintext},
      );
    } on PlatformException catch (e) {
      NexoraLogger.error('SecurityBridge', 'Keystore encrypt failed', e);
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Decrypts [payload] created by [encryptWithKeystore].
  Future<String?> decryptWithKeystore(String payload) async {
    if (!isAndroid) return null;
    try {
      return await _securityChannel.invokeMethod<String>(
        'decryptWithKeystore',
        {'payload': payload},
      );
    } on PlatformException catch (e) {
      NexoraLogger.error('SecurityBridge', 'Keystore decrypt failed', e);
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Checks whether an external Android package is installed (within `<queries>`).
  Future<bool> isPackageInstalled(String packageName) async {
    if (!isAndroid) return false;
    try {
      final res = await _platformChannel.invokeMethod<bool>(
        'isPackageInstalled',
        {'packageName': packageName},
      );
      return res ?? false;
    } on PlatformException catch (e) {
      NexoraLogger.warn('PlatformBridge', 'Package check failed', e);
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Launches a vetted external URI intent, optionally scoped to [packageName].
  Future<bool> launchExternalIntent(String uri, {String? packageName}) async {
    if (!isAndroid) return false;
    try {
      final res = await _platformChannel.invokeMethod<bool>(
        'launchExternalIntent',
        {'uri': uri, 'packageName': packageName},
      );
      return res ?? false;
    } on PlatformException catch (e) {
      NexoraLogger.warn('PlatformBridge', 'Intent launch failed', e);
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Requests Android Picture-in-Picture mode when supported (API 26+).
  Future<bool> enterPictureInPicture() async {
    if (!isAndroid) return false;
    try {
      final res = await _platformChannel.invokeMethod<bool>(
        'enterPictureInPicture',
      );
      return res ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
