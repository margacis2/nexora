import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/miniapp_runtime/miniapp_session_manager.dart';
import 'package:nexora/core/recents/app_recents_service.dart';
import 'package:nexora/features/miniapp_runtime/miniapp_recents_screen.dart';
import 'package:nexora/features/miniapp_runtime/miniapp_runtime_screen.dart';

import '../helpers/test_db.dart';

void main() {
  test('AppRecentsService tracks built-in routes MRU, state & pinning',
      () async {
    final db = createTestDatabase();
    final svc = AppRecentsService(database: db);
    addTearDown(() async {
      svc.dispose();
      await db.close();
    });

    await svc.recordRouteOpened('/tools/calculator');
    await svc.recordRouteOpened('/tools/browser');
    expect(svc.tasks.map((e) => e.id).toList(), ['browser', 'calculator']);

    await svc.updateTaskContext(
      'calculator',
      subtitle: '9+4 = 13',
      extraState: {'expr': '9+4', 'result': '13'},
    );
    expect(svc.tasks.first.id, 'calculator');
    expect(svc.getSavedState('calculator')?['result'], '13');

    await svc.togglePin('calculator');
    await svc.clearUnlockedTasks();
    expect(svc.tasks.map((e) => e.id).toList(), ['calculator']);

    await svc.clearAllTasks();
    expect(svc.tasks, isEmpty);
  });

  testWidgets(
      'MiniAppRecentsScreen unifies built-in apps & mini-apps with Stack/Grid/List, Pin & Close all',
      (tester) async {
    final db = createTestDatabase();
    final tempDir =
        Directory.systemTemp.createTempSync('nexora_recents_widget_');
    final sessionMgr = MiniAppSessionManager(
      database: db,
      snapshotRootProvider: () async => tempDir,
    );
    final appRecents = AppRecentsService(database: db);
    addTearDown(() async {
      sessionMgr.dispose();
      appRecents.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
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
      await appRecents.recordRouteOpened('/tools/calculator');
      await appRecents.updateTaskContext(
        'calculator',
        subtitle: '9+4 = 13',
        extraState: {'expr': '9+4', 'result': '13'},
      );
    });

    Widget wrap(Widget child, ThemeMode mode) {
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => db),
          miniAppSessionManagerProvider.overrideWith((ref) => sessionMgr),
          appRecentsServiceProvider.overrideWith((ref) => appRecents),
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

    // Built-in MRU task appears alongside live Mini-App
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('9+4 = 13'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch layout modes: Grid & List
    await tester.tap(find.byTooltip('Grid View'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('Instagram Web'), findsOneWidget);
    expect(find.text('Live in memory'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('List View'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('https://www.instagram.com/'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open Task options & Lock Calculator in Recents
    await tester.tap(find.byTooltip('Task options').first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Lock / Pin in Recents'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 250));

    // Landscape 640x360 light mode
    tester.view.physicalSize = const Size(640, 360);
    await tester.pumpWidget(
      wrap(const MiniAppRecentsScreen(), ThemeMode.light),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    // Close all spares pinned Calculator
    await tester.tap(find.text('Close all'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Calculator'), findsOneWidget);
    expect(find.text('Instagram Web'), findsNothing);
    expect(tester.takeException(), isNull);

    // Clear Locked removes everything
    await tester.runAsync(() => appRecents.clearAllTasks());
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('No recent apps yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MiniAppRuntimeScreen renders missing state cleanly at 320px dark mode',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await db.close();
    });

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
  });
}
