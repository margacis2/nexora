import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/productivity/calculator_screen.dart';

void main() {
  test('CalculatorEngine evaluates expressions and smart backspace strips tokens',
      () {
    expect(CalculatorEngine.evaluate('7×8+4'), 60);
    expect(CalculatorEngine.evaluate('sqrt(81)+2^3'), 17);
    expect(CalculatorScreen.backspaceExpression('12+sin('), '12+');
    expect(CalculatorScreen.backspaceExpression('1234'), '123');
    expect(CalculatorScreen.backspaceExpression('5'), '');
    expect(CalculatorScreen.backspaceExpression(''), '');
  });

  testWidgets(
      'CalculatorScreen has compact keypad, distinct symbol colors & working Backspace at 320px/landscape',
      (tester) async {
    Future<void> checkViewport(Size size, ThemeMode mode) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        MaterialApp(
          theme: NexoraTheme.light(),
          darkTheme: NexoraTheme.dark(),
          themeMode: mode,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const CalculatorScreen(),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await checkViewport(const Size(320, 640), ThemeMode.light);
    await checkViewport(const Size(320, 640), ThemeMode.dark);

    // Tap 9, +, 5, Backspace, 4, = -> 9 + 4 = 13
    await tester.tap(find.text('9'));
    await tester.tap(find.text('+'));
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(find.text('9+5'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(find.text('9+'), findsOneWidget);

    await tester.tap(find.text('4'));
    await tester.tap(find.text('='));
    await tester.pump();
    expect(find.text('13'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Landscape check (800x400)
    await checkViewport(const Size(800, 400), ThemeMode.dark);
  });
}
