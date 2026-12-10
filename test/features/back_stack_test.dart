import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/router/app_router.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/modules/module_registry.dart';
import 'package:nexora/features/documents/pdf_tools_screen.dart';
import 'package:nexora/features/file_manager/file_manager_screen.dart';
import 'package:nexora/features/maps/maps_screen.dart';
import 'package:nexora/features/productivity/calculator_screen.dart';

import '../helpers/test_db.dart';

void main() {
  testWidgets(
      'AdaptiveShell Back returns to Home from Explore/Recents before exiting, and GoRouter records built-in apps in Recents',
      (tester) async {
    final db = createTestDatabase();
    await tester.runAsync(() => ModuleRegistry.ensureSeeded(db));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() => db.close());
    });

    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    final recents = container.read(appRecentsServiceProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: NexoraTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    // Switch to Explore branch
    await tester.tap(find.byIcon(Icons.explore_outlined).first);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Explore NEXORA'), findsOneWidget);

    // Trigger Android system Back: should switch back to Home, not exit
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Installed Mini-Apps'), findsOneWidget);

    // Push Calculator via router -> recorded automatically in AppRecentsService -> Back returns to Home
    router.push('/tools/calculator');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.byType(CalculatorScreen), findsOneWidget);
    expect(recents.tasks.any((t) => t.id == 'calculator'), isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CalculatorScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Modules step back internally via PopScope before exiting route',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() => db.close());
    });

    // 1. MapsScreen closes Directions drawer on Back before popping route
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MapsScreen(offlineMapForTesting: true),
                    ),
                  ),
                  child: const Text('Open Maps'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Maps'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.tap(find.byTooltip('Directions'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Destination'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Destination'), findsNothing);
    expect(find.text('Maps & Explore'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Open Maps'), findsOneWidget);

    // 2. PdfToolsScreen switches from Tools tab back to Library tab before popping
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PdfToolsScreen(),
                    ),
                  ),
                  child: const Text('Open PDF'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open PDF'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.tap(find.text('Tools'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('PDF Library'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Open PDF'), findsOneWidget);

    // 3. FileManagerScreen returns from Browse/Search tab to Home tab before popping
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.dark(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FileManagerScreen(),
                    ),
                  ),
                  child: const Text('Open Files'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Files'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.tap(find.text('Search'));
    await tester.pump(const Duration(milliseconds: 150));

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('File Manager'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('Open Files'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
