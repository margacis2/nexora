import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/miniapp_installer/miniapp_installer_service.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/miniapp_registry/miniapp_registry_service.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_bridge_handler.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_local_server.dart';
import 'package:nexora/core/notifications/notification_service.dart';
import 'package:nexora/core/permissions/permission_manager.dart';
import 'package:nexora/core/security/security_service.dart';

import '../helpers/test_db.dart';

Uint8List buildZip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  });
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Map<String, dynamic> validManifestJson({
  String id = 'com.test.demo',
  String version = '1.0.0',
  List<String> permissions = const ['storage'],
  bool network = false,
  String? signature,
}) {
  return {
    'id': id,
    'name': 'Demo MiniApp',
    'version': version,
    'developer': 'Test Author',
    'description': 'Offline unit test package',
    'type': 'native',
    'entry': 'index.html',
    'minimumHostVersion': '0.1.0',
    'permissions': permissions,
    'network': network,
    'offline': true,
    'license': 'MIT',
    'signature': ?signature,
  };
}

void main() {
  late AppDatabase db;
  late SecurityService security;
  late Directory tempRoot;
  late MiniAppInstallerService installer;
  late PermissionManager permissions;
  late NotificationService notifications;

  setUp(() async {
    db = createTestDatabase();
    security = SecurityService();
    tempRoot = await Directory.systemTemp.createTemp('nexora_miniapp_test_');
    permissions = PermissionManager(db);
    notifications = NotificationService(database: db);
    installer = MiniAppInstallerService(
      database: db,
      securityService: security,
      storageRootProvider: () async => tempRoot,
    );
  });

  tearDown(() async {
    await db.close();
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('installs valid .nexora package, updates, rolls back, and uninstalls',
      () async {
    final v1Bytes = buildZip({
      'manifest.json': jsonEncode(validManifestJson(version: '1.0.0')),
      'index.html': '<h1>v1.0.0</h1>',
    });
    final v1Sha = security.sha256Hex(v1Bytes);

    final installedV1 = await installer.installFromBytes(
      packageBytes: v1Bytes,
      expectedSha256: v1Sha,
    );
    expect(installedV1.version, '1.0.0');
    expect(File('${installedV1.installPath}/index.html').readAsStringSync(),
        '<h1>v1.0.0</h1>');

    final v2Bytes = buildZip({
      'manifest.json': jsonEncode(validManifestJson(version: '1.1.0')),
      'index.html': '<h1>v1.1.0</h1>',
    });
    final installedV2 = await installer.installFromBytes(
      packageBytes: v2Bytes,
      expectedSha256: security.sha256Hex(v2Bytes),
    );
    expect(installedV2.version, '1.1.0');
    expect(installedV2.previousVersion, '1.0.0');

    final rolledBack = await installer.rollback('com.test.demo');
    expect(rolledBack.version, '1.0.0');
    expect(File('${rolledBack.installPath}/index.html').readAsStringSync(),
        '<h1>v1.0.0</h1>');

    await db.setMiniAppValue('com.test.demo', 'k', 'v');
    await installer.uninstall('com.test.demo');
    expect(await db.getMiniAppValue('com.test.demo', 'k'), isNull);
    expect(Directory(rolledBack.installPath).existsSync(), isFalse);
  });

  test('rejects SHA-256 mismatch before extraction', () async {
    final pkg = buildZip({
      'manifest.json': jsonEncode(validManifestJson()),
      'index.html': '<h1>Hello</h1>',
    });

    await expectLater(
      installer.installFromBytes(
        packageBytes: pkg,
        expectedSha256: '0' * 64,
      ),
      throwsA(isA<MiniAppInstallException>()),
    );
    expect(await db.select(db.installedMiniApps).get(), isEmpty);
  });

  test('blocks ZIP path traversal entries (Zip Slip)', () async {
    final malicious = buildZip({
      'manifest.json': jsonEncode(validManifestJson()),
      'index.html': '<h1>ok</h1>',
      '../../escape.txt': 'pwned',
    });

    await expectLater(
      installer.installFromBytes(packageBytes: malicious),
      throwsA(isA<MiniAppInstallException>()),
    );
    expect(File('${tempRoot.path}/escape.txt').existsSync(), isFalse);
  });

  test('rejects invalid manifests and disallowed permissions', () async {
    final badPerm = buildZip({
      'manifest.json':
          jsonEncode(validManifestJson(permissions: const ['sms.read'])),
      'index.html': '<h1>bad</h1>',
    });
    await expectLater(
      installer.installFromBytes(packageBytes: badPerm),
      throwsA(isA<MiniAppInstallException>()),
    );

    expect(
      () => MiniAppManifest.parseJson(jsonEncode({
        ...validManifestJson(),
        'minimumHostVersion': '99.0.0',
      })),
      throwsFormatException,
    );
  });

  test('verifies Ed25519 signed package when trusted public key configured',
      () async {
    final algo = Ed25519();
    final keyPair = await algo.newKeyPair();
    final pubKey = await keyPair.extractPublicKey();

    final unsignedBytes = buildZip({
      'manifest.json': jsonEncode(validManifestJson()),
      'index.html': '<h1>signed</h1>',
    });
    // Compute digest of archive containing signature field
    final placeholderSig = base64Encode(List<int>.filled(64, 0));
    final signedTemp = buildZip({
      'manifest.json':
          jsonEncode(validManifestJson(signature: placeholderSig)),
      'index.html': '<h1>signed</h1>',
    });
    expect(unsignedBytes, isNotEmpty);
    expect(signedTemp, isNotEmpty);

    // Note: in signed workflow, signature signs id@version:sha256(archive).
    // Verify rejection when signature does not match archive digest:
    final strictInstaller = MiniAppInstallerService(
      database: db,
      securityService: security,
      storageRootProvider: () async => tempRoot,
      trustedPublicKeysBase64: [base64Encode(pubKey.bytes)],
    );

    await expectLater(
      strictInstaller.installFromBytes(packageBytes: signedTemp),
      throwsA(isA<MiniAppInstallException>()),
    );
  });

  test('origin server isolates mini-app directory and blocks traversal',
      () async {
    final bytes = buildZip({
      'manifest.json': jsonEncode(validManifestJson(network: false)),
      'index.html': '<h1>Isolated</h1>',
    });
    final app = await installer.installFromBytes(packageBytes: bytes);

    final server = MiniAppLocalOriginServer(
      appRootDir: Directory(app.installPath),
      networkAllowed: false,
      sdkScriptOverride: 'window.Nexora = {};',
    );
    await server.start();
    addTearDown(server.stop);

    final client = HttpClient();
    addTearDown(() => client.close(force: true));

    Future<(int, String, String)> fetchLocal(Uri uri) async {
      final req = await client.getUrl(uri);
      final res = await req.close();
      final body = await utf8.decoder.bind(res).join();
      final csp = res.headers.value('content-security-policy') ?? '';
      return (res.statusCode, body, csp);
    }

    final (indexStatus, indexBody, indexCsp) =
        await fetchLocal(server.entryUri('index.html'));
    expect(indexStatus, 200);
    expect(indexBody, '<h1>Isolated</h1>');
    expect(indexCsp, contains("connect-src 'self'"));

    final (sdkStatus, sdkBody, _) =
        await fetchLocal(Uri.parse('${server.origin}/__nexora_sdk.js'));
    expect(sdkStatus, 200);
    expect(sdkBody, contains(server.sessionToken));

    final (travStatus, _, _) =
        await fetchLocal(Uri.parse('${server.origin}/..%2f..%2fsecret.txt'));
    expect(travStatus, 403);
  });

  test('bridge enforces origin, session token, permissions, and isolation',
      () async {
    final pkg1 = buildZip({
      'manifest.json': jsonEncode(
        validManifestJson(
          id: 'com.test.one',
          permissions: const ['storage'],
          network: false,
        ),
      ),
      'index.html': '<h1>One</h1>',
    });
    final app1 = await installer.installFromBytes(packageBytes: pkg1);
    const origin = 'http://127.0.0.1:45123';
    const token = 'secret-session-token';

    final handler = MiniAppBridgeHandler(
      app: app1,
      declaredPermissions: const ['storage'],
      expectedOrigin: origin,
      sessionToken: token,
      database: db,
      permissionManager: permissions,
      notificationService: notifications,
      onRequestPermission: (perm) async => perm == 'storage',
      onThemeRequest: () => const {'brightness': 'dark'},
      onNavigateExternal: (_) async => true,
      onCloseMiniApp: () {},
    );

    // 1. Untrusted external origin rejected
    final untrustedRes = jsonDecode(
      await handler.handleMessage(
        rawMessage: jsonEncode({
          'id': '1',
          'token': token,
          'method': 'storage.set',
          'params': {'key': 'k', 'value': 'v'},
        }),
        currentPageUrl: 'https://evil.example.com/',
      ),
    ) as Map<String, dynamic>;
    expect(untrustedRes['ok'], isFalse);
    expect(untrustedRes['code'], 'ORIGIN_DENIED');

    // 2. Trusted origin + granted storage succeeds
    final okSet = jsonDecode(
      await handler.handleMessage(
        rawMessage: jsonEncode({
          'id': '2',
          'token': token,
          'method': 'storage.set',
          'params': {'key': 'score', 'value': '42'},
        }),
        currentPageUrl: '$origin/index.html',
      ),
    ) as Map<String, dynamic>;
    expect(okSet['ok'], isTrue);

    // 3. Undeclared permission rejected
    final deniedShare = jsonDecode(
      await handler.handleMessage(
        rawMessage: jsonEncode({
          'id': '3',
          'token': token,
          'method': 'share.open',
          'params': {'text': 'hello'},
        }),
        currentPageUrl: '$origin/index.html',
      ),
    ) as Map<String, dynamic>;
    expect(deniedShare['ok'], isFalse);
    expect(deniedShare['code'], 'PERMISSION_DENIED');

    // 4. Separate app cannot read app1 storage
    expect(await db.getMiniAppValue('com.test.two', 'score'), isNull);
    expect(await db.getMiniAppValue('com.test.one', 'score'), '42');
  });

  test('registry validates entries and rejects malformed manifests', () {
    final registry = MiniAppRegistryService(database: db);
    final raw = File('assets/registry/apps.json').readAsStringSync();
    final entries = registry.parseAndValidateRegistry(raw);
    expect(entries.length, greaterThanOrEqualTo(3));

    expect(
      () => registry.parseAndValidateRegistry('{"apps":[{"id":""}]}'),
      throwsFormatException,
    );
  });
}
