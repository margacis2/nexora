import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/miniapp_registry/miniapp_registry_service.dart';
import 'package:nexora/core/updates/github_update_service.dart';
import 'package:nexora/shared/widgets/update_dialogs.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late MiniAppRegistryService registry;
  late GitHubUpdateService updater;

  setUp(() {
    db = createTestDatabase();
    registry = MiniAppRegistryService(database: db);
    updater = GitHubUpdateService(database: db, registryService: registry);
  });

  tearDown(() async {
    await db.close();
  });

  test('parseReleaseIfNewer detects newer GitHub release and arm64 APK asset', () {
    final same = updater.parseReleaseIfNewer({
      'tag_name': 'v0.1.0',
      'html_url': 'https://github.com/margacis2/nexora/releases/tag/v0.1.0',
    });
    expect(same, isNull);

    final newer = updater.parseReleaseIfNewer({
      'tag_name': 'v0.2.0',
      'html_url': 'https://github.com/margacis2/nexora/releases/tag/v0.2.0',
      'body': 'Bug fixes & mini-app studio',
      'assets': [
        {
          'name': 'app-armeabi-v7a-release.apk',
          'browser_download_url': 'https://example.com/v7a.apk',
        },
        {
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': 'https://example.com/arm64.apk',
        },
      ],
    });
    expect(newer, isNotNull);
    expect(newer!.latestVersion, '0.2.0');
    expect(newer.apkDownloadUrl, 'https://example.com/arm64.apk');
  });

  test('checkMiniAppUpdates detects updates and honors Skip persistence', () async {
    final now = DateTime.utc(2026, 12, 12);
    await db.into(db.installedMiniApps).insert(
          InstalledMiniAppsCompanion.insert(
            id: 'com.nexora.web.instagram',
            name: 'Instagram Web',
            version: '1.0.0',
            developer: 'NEXORA',
            description: 'IG',
            type: 'webapp',
            entry: 'https://www.instagram.com/',
            minimumHostVersion: '0.1.0',
            license: 'MIT',
            installPath: '/tmp/ig',
            sha256: 'a' * 64,
            installedAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.registryCacheEntries).insert(
          RegistryCacheEntriesCompanion.insert(
            id: 'com.nexora.web.instagram',
            name: 'Instagram Web',
            developer: 'NEXORA',
            description: 'IG',
            category: 'web-apps',
            appType: const Value('webapp'),
            version: '1.1.0',
            packageUrl:
                'https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/apps/instagram/instagram.nexora',
            sha256: 'b' * 64,
            license: 'MIT',
            addedAt: now,
            cachedAt: now,
          ),
        );

    final unskipped = await updater.checkMiniAppUpdates(syncRemote: false);
    expect(unskipped.length, 1);
    expect(unskipped.first.remote.version, '1.1.0');

    await updater.skipMiniAppVersion('com.nexora.web.instagram', '1.1.0');
    final afterSkip = await updater.checkMiniAppUpdates(syncRemote: false);
    expect(afterSkip, isEmpty);

    final forced = await updater.checkMiniAppUpdates(
      syncRemote: false,
      includeSkipped: true,
    );
    expect(forced.length, 1);
  });

  testWidgets('Update dialogs render Update and Skip actions and persist Skip',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          githubUpdateServiceProvider.overrideWithValue(updater),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showNexoraAppUpdateDialog(
                  context,
                  ref,
                  const NexoraAppUpdateInfo(
                    currentVersion: '0.1.0',
                    latestVersion: '0.3.0',
                    releaseUrl: 'https://github.com/margacis2/nexora/releases',
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('NEXORA v0.3.0 Available'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(await db.getSetting('skipped_nexora_release_version'), '0.3.0');
  });

  test('bundled registry points to live margacis2/nexora-miniapps repo', () async {
    final raw =
        jsonDecode(await db.getSetting('nonexistent') ?? '{"ok":true}') as Map;
    expect(raw['ok'], isTrue);
    expect(
      MiniAppRegistryService.defaultRegistryUrl,
      'https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/registry/apps.json',
    );
  });
}
