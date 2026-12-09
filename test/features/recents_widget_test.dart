import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_session_manager.dart';
import 'package:nexora/features/miniapp_runtime/miniapp_recents_screen.dart';
import 'package:nexora/features/miniapp_runtime/miniapp_runtime_screen.dart';

import '../helpers/test_db.dart';

void main() {
  testWidgets(
      'MiniAppRecentsScreen displays persisted cards, Close all, dark mode, 320px 1.3x, and landscape',
      (tester) async {
    final db = createTestDatabase();
    final tempDir =
        Directory.systemTemp.createTempSync('nexora_recents_widget_');
    final sessionMgr = MiniAppSessionManager(
      database: db,
      snapshotRootProvider: () async => tempDir,
    );
    addTearDown(() async {
      sessionMgr.dispose();
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    await tester.runAsync(() async {
      await sessionMgr.registerOrTouchSession(
        MiniAppSession(
          appId: 'com.nexora.social.ig',
          appName: 'Instagram Web',
          appType: 'webapp',
          currentUrl: 'https://www.instagram.com/',
        ),
      );
    });

    Widget wrap(Widget child, ThemeMode mode) {
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => db),
          miniAppSessionManagerProvider.overrideWith((ref) => sessionMgr),
        ],
        child: MaterialApp(
          theme: NexoraTheme.light(reduceMotion: true),
          darkTheme: NexoraTheme.dark(reduceMotion: true),
          themeMode: mode,
          home: child,
        ),
      );
    }

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: wrap(const MiniAppRecentsScreen(), ThemeMode.dark),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Instagram Web'), findsOneWidget);
    expect(find.text('Live in memory'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Landscape 640x360 light mode
    tester.view.physicalSize = const Size(640, 360);
    await tester.pumpWidget(
      wrap(const MiniAppRecentsScreen(), ThemeMode.light),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    // Close all empties list cleanly
    await tester.tap(find.text('Close all'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No recent mini-apps'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Unmount and pump once cleanly before closing Drift streams
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('MiniAppRuntimeScreen renders missing state cleanly at 320px dark mode',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(db.close);

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWith((ref) => db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(reduceMotion: true),
          home: const MiniAppRuntimeScreen(appId: 'com.missing.app'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Cannot launch mini-app'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
