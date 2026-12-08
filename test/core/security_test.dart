import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/logging/nexora_logger.dart';
import 'package:nexora/core/security/security_service.dart';

void main() {
  test('AES-256-GCM backup encryption roundtrips and rejects wrong passphrase',
      () async {
    final sec = SecurityService();
    const original = '{"notes":[{"title":"Private","content":"Top secret"}]}';
    final encrypted = await sec.encryptBackup(
      plaintextJson: original,
      passphrase: 'correct-horse-battery',
    );
    expect(encrypted, isNot(contains('Top secret')));

    final decrypted = await sec.decryptBackup(
      encryptedEnvelopeJson: encrypted,
      passphrase: 'correct-horse-battery',
    );
    expect(decrypted, original);

    await expectLater(
      sec.decryptBackup(
        encryptedEnvelopeJson: encrypted,
        passphrase: 'wrong-passphrase',
      ),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });

  test('Ed25519 signature verification accepts valid and rejects tampered bytes',
      () async {
    final sec = SecurityService();
    final algo = Ed25519();
    final keyPair = await algo.newKeyPair();
    final pubKey = await keyPair.extractPublicKey();
    final message = utf8.encode('nexora-package-digest-v1');
    final sig = await algo.sign(message, keyPair: keyPair);

    final valid = await sec.verifyEd25519Signature(
      messageBytes: message,
      signatureBase64: base64Encode(sig.bytes),
      publicKeyBase64: base64Encode(pubKey.bytes),
    );
    expect(valid, isTrue);

    final tampered = await sec.verifyEd25519Signature(
      messageBytes: utf8.encode('nexora-package-tampered'),
      signatureBase64: base64Encode(sig.bytes),
      publicKeyBase64: base64Encode(pubKey.bytes),
    );
    expect(tampered, isFalse);
  });

  test('NexoraLogger redacts bearer tokens and API keys', () {
    const raw =
        'Calling endpoint with Authorization: Bearer secret_abc123 and api_key=sk-test-999';
    final cleaned = NexoraLogger.sanitize(raw);
    expect(cleaned, isNot(contains('secret_abc123')));
    expect(cleaned, isNot(contains('sk-test-999')));
    expect(cleaned, contains('[REDACTED]'));
  });
}
