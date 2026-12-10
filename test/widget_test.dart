import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/app/app.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/shared/widgets/adaptive_shell.dart';

import 'helpers/test_db.dart';

void main() {
  Widget buildTestApp() {
    final db = createTestDatabase();
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWith((ref) {
          ref.onDispose(db.close);
          return db;
        }),
      ],
      child: const NexoraApp(),
    );
  }

  Future<void> unmountAndDrain(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('launches NEXORA, navigates all 4 tabs, and persists theme',
      (tester) async {
    tester.view.physicalSize = const Size(393, 851);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('NEXORA'), findsOneWidget);
    expect(find.text('Pinned Favorites'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NexoraBottomNavBar),
        matching: find.text('Explore'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Explore NEXORA'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NexoraBottomNavBar),
        matching: find.text('Search'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Universal Search'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NexoraBottomNavBar),
        matching: find.text('Settings'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);
    expect(tester.takeException(), isNull);

    await unmountAndDrain(tester);
  });

  testWidgets('adapts cleanly without overflow on 320px phone and 840px tablet',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: buildTestApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NexoraBottomNavBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(840, 600);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);

    await unmountAndDrain(tester);
  });
}
