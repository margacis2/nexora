import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto_lib;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../platform/android/android_platform_bridge.dart';
import '../logging/nexora_logger.dart';

/// Security status snapshot surfaced in Settings and Security Audit views.
class SecurityStatusSnapshot {
  const SecurityStatusSnapshot({
    required this.keystoreAvailable,
    required this.secureStorageAvailable,
    required this.apiLevel,
    required this.securityPatch,
    required this.hardwareBackedExpected,
  });

  final bool keystoreAvailable;
  final bool secureStorageAvailable;
  final int apiLevel;
  final String securityPatch;
  final bool hardwareBackedExpected;
}

/// Provides Keystore-backed secret storage, SHA-256 hashing, Ed25519 signature
/// verification, and AES-256-GCM authenticated backup encryption.
class SecurityService {
  SecurityService({
    FlutterSecureStorage? secureStorage,
    AndroidPlatformBridge? platformBridge,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _platformBridge = platformBridge ?? const AndroidPlatformBridge();

  final FlutterSecureStorage _secureStorage;
  final AndroidPlatformBridge _platformBridge;

  final AesGcm _aesGcm = AesGcm.with256bits();
  final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 120000,
    bits: 256,
  );
  final Ed25519 _ed25519 = Ed25519();

  static const _backupEnvelopeFormat = 'nexora-backup-v1';

  /// Probes Keystore and secure storage availability without storing secrets.
  Future<SecurityStatusSnapshot> inspectSecurityStatus() async {
    final meta = await _platformBridge.getSecurityMetadata();
    final keystoreOk = await _platformBridge.isKeystoreAvailable();
    var storageOk = false;
    try {
      await _secureStorage.containsKey(key: '_nexora_probe');
      storageOk = true;
    } catch (e) {
      NexoraLogger.warn('SecurityService', 'Secure storage probe failed', e);
    }
    return SecurityStatusSnapshot(
      keystoreAvailable: keystoreOk,
      secureStorageAvailable: storageOk,
      apiLevel: (meta['apiLevel'] as int?) ?? 0,
      securityPatch: (meta['securityPatch'] as String?) ?? 'unknown',
      hardwareBackedExpected: (meta['hardwareBackedExpected'] as bool?) ?? false,
    );
  }

  /// Stores a credential (e.g. optional user AI API key) in secure storage.
  /// On Android, wraps value using the Keystore AES-GCM key when available
  /// for defense-in-depth on top of `FlutterSecureStorage`.
  Future<void> writeSecret(String key, String value) async {
    if (key.trim().isEmpty) {
      throw ArgumentError('Secret key cannot be empty');
    }
    final wrapped = await _platformBridge.encryptWithKeystore(value);
    final stored = wrapped != null ? 'ks:$wrapped' : 'raw:$value';
    await _secureStorage.write(key: key, value: stored);
  }

  /// Reads a stored credential, transparently unwrapping Keystore wrapping.
  Future<String?> readSecret(String key) async {
    final stored = await _secureStorage.read(key: key);
    if (stored == null) return null;
    if (stored.startsWith('ks:')) {
      return _platformBridge.decryptWithKeystore(stored.substring(3));
    }
    if (stored.startsWith('raw:')) {
      return stored.substring(4);
    }
    return stored;
  }

  /// Removes a single stored credential.
  Future<void> deleteSecret(String key) async {
    await _secureStorage.delete(key: key);
  }

  /// Wipes all secure-storage credentials managed by NEXORA.
  Future<void> deleteAllSecrets() async {
    await _secureStorage.deleteAll();
  }

  /// Computes lowercase hex SHA-256 digest of [bytes].
  String sha256Hex(List<int> bytes) {
    return crypto_lib.sha256.convert(bytes).toString();
  }

  /// Verifies an Ed25519 signature over [messageBytes] given base64 keys.
  Future<bool> verifyEd25519Signature({
    required List<int> messageBytes,
    required String signatureBase64,
    required String publicKeyBase64,
  }) async {
    try {
      final sigBytes = base64Decode(signatureBase64.trim());
      final pubBytes = base64Decode(publicKeyBase64.trim());
      final publicKey = SimplePublicKey(pubBytes, type: KeyPairType.ed25519);
      final signature = Signature(sigBytes, publicKey: publicKey);
      return await _ed25519.verify(messageBytes, signature: signature);
    } catch (e) {
      NexoraLogger.warn('SecurityService', 'Signature verification failed', e);
      return false;
    }
  }

  /// Encrypts a JSON backup string using PBKDF2-HMAC-SHA256 + AES-256-GCM.
  Future<String> encryptBackup({
    required String plaintextJson,
    required String passphrase,
  }) async {
    if (passphrase.length < 8) {
      throw ArgumentError('Backup passphrase must be at least 8 characters');
    }
    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final secretBox = await _aesGcm.encrypt(
      utf8.encode(plaintextJson),
      secretKey: secretKey,
      nonce: nonce,
      aad: utf8.encode(_backupEnvelopeFormat),
    );
    final envelope = <String, Object>{
      'format': _backupEnvelopeFormat,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': 120000,
      'cipher': 'AES-256-GCM',
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'mac': base64Encode(secretBox.mac.bytes),
      'ciphertext': base64Encode(secretBox.cipherText),
    };
    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Decrypts and authenticates an encrypted backup created by [encryptBackup].
  Future<String> decryptBackup({
    required String encryptedEnvelopeJson,
    required String passphrase,
  }) async {
    final decoded = jsonDecode(encryptedEnvelopeJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup envelope');
    }
    if (decoded['format'] != _backupEnvelopeFormat) {
      throw const FormatException('Unsupported backup format');
    }
    final salt = base64Decode(decoded['salt'] as String);
    final nonce = base64Decode(decoded['nonce'] as String);
    final mac = Mac(base64Decode(decoded['mac'] as String));
    final cipherText = base64Decode(decoded['ciphertext'] as String);
    final iterations = (decoded['iterations'] as int?) ?? 120000;

    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final secretKey = await kdf.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    final box = SecretBox(cipherText, nonce: nonce, mac: mac);
    final clearBytes = await _aesGcm.decrypt(
      box,
      secretKey: secretKey,
      aad: utf8.encode(_backupEnvelopeFormat),
    );
    return utf8.decode(clearBytes);
  }

  Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => rng.nextInt(256)),
    );
  }
}
