import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/app.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/design/design_system.dart';
import 'package:nexora/core/modules/module_registry.dart';
import 'package:nexora/features/home/home_screen.dart';
import 'package:nexora/features/productivity/calculator_screen.dart';
import 'package:nexora/shared/widgets/nexora_ui_components.dart';

import '../helpers/test_db.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('ModuleTheme covers all 15 built-in modules with WCAG AA contrast', () {
    final light = ModuleTheme.light();
    final dark = ModuleTheme.dark();

    for (final spec in ModuleRegistry.builtInModules) {
      final lp = light.paletteFor(spec.id);
      final dp = dark.paletteFor(spec.id);
      expect(lp.id, equals(spec.id));
      expect(dp.id, equals(spec.id));

      // Light accent vs white card & onAccent vs dark accent must pass >= 4.5:1
      expect(
        _contrastRatio(lp.accent, Colors.white),
        greaterThanOrEqualTo(4.5),
        reason: '${spec.id} light accent contrast failed',
      );
      expect(
        _contrastRatio(dp.accent, NexoraColors.darkSurface),
        greaterThanOrEqualTo(4.5),
        reason: '${spec.id} dark accent contrast failed',
      );
    }
  });

  test('All 15 bundled module SVGs parse cleanly with vector commands', () {
    for (final spec in ModuleRegistry.builtInModules) {
      final file = File('assets/branding/modules/${spec.id}.svg');
      expect(file.existsSync(), isTrue, reason: 'Missing SVG for ${spec.id}');
      final parsed = NexoraSvgIcon.parseXml(file.readAsStringSync());
      expect(
        parsed.commands,
        isNotEmpty,
        reason: '${spec.id}.svg parsed 0 draw commands',
      );
    }
  });

  testWidgets('NexoraMiniAppAvatar renders fallback gradient initial',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: NexoraTheme.light(),
        home: const Scaffold(
          body: Center(
            child: NexoraMiniAppAvatar(
              appId: 'com.example.test',
              name: 'Focus Timer',
              iconPath: null,
              size: 48,
            ),
          ),
        ),
      ),
    );
    expect(find.text('F'), findsOneWidget);
  });

  testWidgets('NexoraEmptyState, Card, Tile, Chip, Sheet work in light & dark at 320px',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final theme in [
      NexoraTheme.light(reduceMotion: true),
      NexoraTheme.dark(reduceMotion: false),
    ]) {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            theme: theme,
            home: NexoraScaffold(
              moduleId: 'pdf_tools',
              title: 'PDF Workspace',
              subtitle: 'Red-orange module theme',
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  NexoraCard(
                    child: NexoraTile(
                      title: 'Test Document Tile',
                      subtitle: 'Press scale & module palette',
                      leading: const ModuleIcon(moduleId: 'pdf_tools'),
                      onTap: () {},
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    children: [
                      NexoraChip(label: 'All', selected: true),
                      NexoraChip(label: 'Starred', selected: false),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const NexoraEmptyState(
                    icon: Icons.description_outlined,
                    title: 'Vector empty state',
                    message: 'Drawn with CustomPainter without bitmap bloat.',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'HomeScreen & Floating Pill Shell + Hero push work at 320px/1.3x and landscape',
      (tester) async {
    final db = createTestDatabase();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) {
            ref.onDispose(db.close);
            return db;
          }),
        ],
        child: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: NexoraApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('NEXORA'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Switch to landscape (> 600px NavigationRail + responsive Hero launch)
    tester.view.physicalSize = const Size(840, 420);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Tap Calculator module inside HomeScreen to verify Hero + NexoraScaffold transition cleanly
    final calcFinder = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.text('Calculator'),
    );
    await tester.ensureVisible(calcFinder.first);
    await tester.pumpAndSettle();
    await tester.tap(calcFinder.first);
    await tester.pumpAndSettle();
    expect(find.byType(CalculatorScreen), findsOneWidget);
    expect(find.text('Compact scientific & expression keypad'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
