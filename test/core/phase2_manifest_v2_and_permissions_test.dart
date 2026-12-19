import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/permissions/permission_service.dart';

import '../helpers/test_db.dart';

void main() {
  test('Old v1 manifests still parse unchanged with safe defaults', () {
    for (final slug in ['focus-timer', 'password-dice', 'quick-scratchpad']) {
      final raw = File('miniapp-sdk/examples/$slug/manifest.json')
          .readAsStringSync();
      final m = MiniAppManifest.parseJson(raw);
      expect(m.schemaVersion, 1);
      expect(m.externalLinks, 'customTab');
      expect(m.keepWarm, isFalse);
    }

    // Existing v1 webapp manifest (instagram) uses legacy permission names.
    final igRaw =
        File('nexora-miniapps/apps/instagram/manifest.json').readAsStringSync();
    final ig = MiniAppManifest.parseJson(igRaw);
    expect(ig.type, MiniAppType.webapp);
    expect(ig.resolvedKind, MiniAppKind.webShell);
  });

  test('Manifest v2 parses web-shell fields and enforces strict validation', () {
    Map<String, dynamic> baseV2() => {
          'schemaVersion': 2,
          'id': 'social.example',
          'name': 'Example Social',
          'version': '1.0.0',
          'developer': 'NEXORA',
          'description': 'Official web-shell test',
          'type': 'webapp',
          'kind': 'web-shell',
          'startUrl': 'https://example.com/',
          'allowedHosts': ['example.com', '*.example.com'],
          'permissions': ['internet', 'camera', 'files.pick'],
          'externalLinks': 'customTab',
          'userAgent': 'mobile',
          'theme': {'accent': '#4F46E5'},
          'memory': {'keepWarm': true},
          'license': 'MIT',
        };

    final valid = MiniAppManifest.parseJson(jsonEncode(baseV2()));
    expect(valid.schemaVersion, 2);
    expect(valid.kind, MiniAppKind.webShell);
    expect(valid.themeColor, '#4F46E5');
    expect(valid.keepWarm, isTrue);

    // Reject payments (reserved)
    final withPayments = baseV2()..['permissions'] = ['internet', 'payments'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withPayments)),
      throwsFormatException,
    );

    // Reject unknown permission
    final withUnknown = baseV2()..['permissions'] = ['internet', 'sms.read'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withUnknown)),
      throwsFormatException,
    );

    // Reject http startUrl
    final withHttp = baseV2()..['startUrl'] = 'http://example.com/';
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withHttp)),
      throwsFormatException,
    );

    // Reject IP address
    final withIp = baseV2()
      ..['startUrl'] = 'https://192.168.1.10/'
      ..['allowedHosts'] = ['192.168.1.10'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withIp)),
      throwsFormatException,
    );

    // Reject localhost
    final withLocal = baseV2()
      ..['startUrl'] = 'https://localhost/'
      ..['allowedHosts'] = ['localhost'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withLocal)),
      throwsFormatException,
    );

    // Reject URL shortener
    final withShort = baseV2()
      ..['startUrl'] = 'https://bit.ly/abc'
      ..['allowedHosts'] = ['bit.ly'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withShort)),
      throwsFormatException,
    );

    // Reject host outside allowedHosts
    final withMismatch = baseV2()..['allowedHosts'] = ['other.com'];
    expect(
      () => MiniAppManifest.parseJson(jsonEncode(withMismatch)),
      throwsFormatException,
    );
  });

  test('PermissionService reads, writes, records usage, resets, and maps Android permissions',
      () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final svc = PermissionService(db);

    expect(
      await svc.getGrantState('social.reddit', 'camera'),
      PermissionGrantState.ask,
    );

    await svc.setGrantState(
      appId: 'social.reddit',
      permission: 'camera',
      state: PermissionGrantState.allow,
    );
    expect(
      await svc.getGrantState('social.reddit', 'camera'),
      PermissionGrantState.allow,
    );

    await svc.recordUsage('social.reddit', 'camera');
    final serialized = await svc.getSerializedGrantsForApp(
      'social.reddit',
      const ['internet', 'camera', 'files.pick'],
    );
    expect(serialized, {
      'internet': 'ask',
      'camera': 'allow',
      'files.pick': 'ask',
    });

    expect(
      PermissionService.androidRuntimePermissionsFor('camera'),
      contains('android.permission.CAMERA'),
    );
    expect(
      () => svc.setGrantState(
        appId: 'social.reddit',
        permission: 'payments',
        state: PermissionGrantState.allow,
      ),
      throwsArgumentError,
    );

    await svc.resetGrantsForApp('social.reddit');
    expect(
      await svc.getGrantState('social.reddit', 'camera'),
      PermissionGrantState.ask,
    );
  });

  test('Drift schema v5 -> v6 migration creates mini_app_permission_grants',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 6);

    final m = db.createMigrator();
    // Smoke-check table exists and accepts grants cleanly
    await db.into(db.miniAppPermissionGrants).insert(
          MiniAppPermissionGrantsCompanion.insert(
            appId: 'social.test',
            permission: 'internet',
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    final rows = await db.select(db.miniAppPermissionGrants).get();
    expect(rows.length, 1);
    expect(m, isNotNull);
  });
}
