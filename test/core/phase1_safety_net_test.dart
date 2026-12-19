import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/feature_flags.dart';
import 'package:nexora/core/miniapp_installer/miniapp_installer_service.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/miniapp_registry/miniapp_registry_service.dart';
import 'package:nexora/core/security/security_service.dart';

import '../helpers/test_db.dart';

void main() {
  test('FeatureFlags default to OFF and persist toggles', () async {
    final db = createTestDatabase();
    addTearDown(db.close);

    final initial = await FeatureFlags.load(db);
    expect(initial.webShellV2, isFalse);
    expect(initial.permissionCenter, isFalse);
    expect(initial.customMiniApps, isFalse);
    expect(initial.auroraThemes, isFalse);

    await db.setSetting(FeatureFlags.keyWebShellV2, 'true');
    await db.setSetting(FeatureFlags.keyAuroraThemes, 'true');
    final reloaded = await FeatureFlags.load(db);
    expect(reloaded.webShellV2, isTrue);
    expect(reloaded.auroraThemes, isTrue);
    expect(reloaded.permissionCenter, isFalse);
    expect(reloaded.customMiniApps, isFalse);
  });

  test('3 example mini-app manifests parse cleanly on host 0.1.1', () {
    for (final slug in ['focus-timer', 'password-dice', 'quick-scratchpad']) {
      final raw = File('miniapp-sdk/examples/$slug/manifest.json')
          .readAsStringSync();
      final m = MiniAppManifest.parseJson(raw);
      expect(m.id, isNotEmpty);
      expect(m.version, isNotEmpty);
      expect(m.entry, 'index.html');
    }
    expect(MiniAppManifest.currentHostVersion, '0.1.1');
  });

  test('Installer happy path, zip-slip rejection, and oversized ZIP rejection',
      () async {
    final db = createTestDatabase();
    final tmp = await Directory.systemTemp.createTemp('nexora_p1_inst_');
    addTearDown(() async {
      await db.close();
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final installer = MiniAppInstallerService(
      database: db,
      securityService: SecurityService(),
      storageRootProvider: () async => tmp,
    );

    // 1. Happy path
    final goodBytes =
        File('assets/miniapps/focus-timer.nexora').readAsBytesSync();
    final installed = await installer.installFromBytes(packageBytes: goodBytes);
    expect(installed.id, 'com.nexora.example.focus');

    // 2. Zip-slip rejection
    final evilZip = Archive()
      ..addFile(ArchiveFile(
        '../evil.txt',
        4,
        utf8.encode('nope'),
      ))
      ..addFile(ArchiveFile(
        'manifest.json',
        2,
        utf8.encode('{}'),
      ));
    final evilBytes = Uint8List.fromList(ZipEncoder().encode(evilZip));
    expect(
      () => installer.installFromBytes(packageBytes: evilBytes),
      throwsA(isA<MiniAppInstallException>()),
    );

    // 3. Oversized entry inside archive rejection
    final bigData = Uint8List(MiniAppInstallerService.maxSingleFileBytes + 10);
    final bigZip = Archive()
      ..addFile(ArchiveFile('manifest.json', 2, utf8.encode('{}')))
      ..addFile(ArchiveFile('big.bin', bigData.length, bigData));
    final bigPayload = Uint8List.fromList(ZipEncoder().encode(bigZip));
    expect(
      () => installer.installFromBytes(packageBytes: bigPayload),
      throwsA(isA<MiniAppInstallException>()),
    );
  });

  test('Registry parses bundled offline seed cleanly', () {
    final db = createTestDatabase();
    addTearDown(db.close);
    final raw = File('assets/registry/apps.json').readAsStringSync();
    final entries =
        MiniAppRegistryService(database: db).parseAndValidateRegistry(raw);
    expect(entries.length, greaterThanOrEqualTo(3));
    expect(entries.any((e) => e.id == 'com.nexora.example.focus'), isTrue);
  });
}
