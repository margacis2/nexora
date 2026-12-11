import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/providers/personalization_provider.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/miniapp_installer/miniapp_installer_service.dart';
import 'package:nexora/core/miniapp_installer/miniapp_manifest.dart';
import 'package:nexora/core/miniapp_registry/miniapp_registry_service.dart';
import 'package:nexora/core/security/security_service.dart';
import 'package:nexora/features/games/games_screen.dart';
import 'package:nexora/features/miniapp_studio/miniapp_studio_screen.dart';
import 'package:nexora/features/miniapp_studio/studio_project.dart';
import 'package:nexora/features/miniapp_studio/studio_storage_service.dart';
import 'package:nexora/features/share/nexora_share_screen.dart';

import '../helpers/test_db.dart';

void main() {
  late AppDatabase db;
  late Directory tempDir;

  setUp(() async {
    db = createTestDatabase();
    tempDir = await Directory.systemTemp.createTemp('nexora_eco_');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('MiniAppManifest supports game type and optional theme/category metadata',
      () {
    final raw = jsonEncode({
      'id': 'com.nexora.game.snake',
      'name': 'Neon Snake',
      'version': '1.0.0',
      'developer': 'NEXORA Games',
      'description': 'Offline HTML5 snake',
      'type': 'game',
      'entry': 'index.html',
      'minimumHostVersion': '0.1.0',
      'permissions': ['storage'],
      'network': false,
      'offline': true,
      'category': 'games',
      'themeColor': '#EC4899',
      'storageLimitMb': 8,
      'license': 'MIT',
    });

    final manifest = MiniAppManifest.parseJson(raw);
    expect(manifest.type, MiniAppType.game);
    expect(manifest.type.isGame, isTrue);
    expect(manifest.type.isStaticLocal, isTrue);
    expect(manifest.category, 'games');
    expect(manifest.themeColor, '#EC4899');
    expect(manifest.storageLimitMb, 8);
  });

  test(
      'StudioProject generates valid manifest and StudioStorageService builds + installs .nexora',
      () async {
    final proj = StudioTemplates.noteSaverApp();
    final files = proj.generateFromVisualDesign();
    expect(files.keys, containsAll(['manifest.json', 'index.html', 'styles.css', 'app.js']));
    final parsed = MiniAppManifest.parseJson(files['manifest.json']!);
    expect(parsed.id, proj.id);

    final studio = StudioStorageService(rootProvider: () async => tempDir);
    final installer = MiniAppInstallerService(
      database: db,
      securityService: SecurityService(),
      storageRootProvider: () async => Directory('${tempDir.path}/installed'),
    );

    final built = await studio.buildAndInstall(
      project: proj,
      installer: installer,
    );
    expect(File(built.filePath).existsSync(), isTrue);
    expect(built.sha256Hex.length, 64);

    final savedProjects = await studio.listProjects();
    expect(savedProjects.map((p) => p.id), contains(proj.id));

    final installed = await db.select(db.installedMiniApps).get();
    expect(installed.map((a) => a.id), contains(proj.id));
  });

  test('MiniAppRegistryService manages trusted repositories and detects updates',
      () async {
    final reg = MiniAppRegistryService(database: db);
    final initial = await reg.getRepositories();
    expect(initial.length, 1);
    expect(initial.first.trustTier, RepositoryTrustTier.official);

    await expectLater(
      () => reg.addRepository(
        name: 'Insecure',
        registryUrl: 'http://example.com/apps.json',
      ),
      throwsFormatException,
    );

    await reg.addRepository(
      name: 'Community Pack',
      registryUrl: 'https://example.com/community/apps.json',
      trustTier: RepositoryTrustTier.community,
    );
    final afterAdd = await reg.getRepositories();
    expect(afterAdd.length, 2);
    expect(afterAdd.last.trustTier, RepositoryTrustTier.community);

    await reg.toggleRepository(afterAdd.last.id, false);
    final afterToggle = await reg.getRepositories();
    expect(afterToggle.last.enabled, isFalse);

    await reg.removeRepository(afterAdd.last.id);
    expect((await reg.getRepositories()).length, 1);

    final installed = [
      InstalledMiniApp(
        id: 'com.demo.app',
        name: 'Demo',
        version: '1.0.0',
        previousVersion: null,
        developer: 'Dev',
        description: 'Desc',
        type: 'web',
        entry: 'index.html',
        minimumHostVersion: '0.1.0',
        permissionsJson: '[]',
        networkAllowed: false,
        offlineCapable: true,
        iconPath: null,
        license: 'MIT',
        installPath: '/tmp/demo',
        backupPath: null,
        sha256: 'a' * 64,
        sourceUrl: null,
        manifestJson: '{}',
        isEnabled: true,
        installedAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    ];
    final catalog = [
      RegistryAppEntry(
        id: 'com.demo.app',
        name: 'Demo',
        developer: 'Dev',
        description: 'Desc',
        category: 'utilities',
        type: 'web',
        version: '1.2.0',
        packageUrl: 'https://example.com/demo.nexora',
        sha256: 'b' * 64,
        packageSizeBytes: 1024,
        permissions: const [],
        networkRequired: false,
        offlineCapable: true,
        license: 'MIT',
        addedAt: DateTime.utc(2026),
      ),
    ];
    final updates = reg.findAvailableUpdates(installed, catalog);
    expect(updates.containsKey('com.demo.app'), isTrue);
  });

  test('PersonalizationState round-trips cleanly', () {
    const original = PersonalizationState(
      homeLayout: HomeLayoutMode.list,
      iconSize: IconSizePreset.large,
      fontScale: 1.15,
      wallpaperTint: WallpaperTintPreset.cyanAurora,
    );
    final decoded = PersonalizationState.fromJson(original.toJson());
    expect(decoded.homeLayout, HomeLayoutMode.list);
    expect(decoded.iconSize, IconSizePreset.large);
    expect(decoded.fontScale, 1.15);
    expect(decoded.wallpaperTint, WallpaperTintPreset.cyanAurora);
  });

  testWidgets(
      'Studio, Games, and Share screens render cleanly at 320px and 1.3x text scale',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final screen in const <Widget>[
      MiniAppStudioScreen(),
      GamesScreen(),
      NexoraShareScreen(),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: NexoraTheme.dark(reduceMotion: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: screen,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}
