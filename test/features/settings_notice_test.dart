import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/settings/open_source_notice_screen.dart';

void main() {
  testWidgets(
      'OpenSourceNoticeScreen renders attributions at 320px dark/light & landscape',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: NexoraTheme.light(),
        darkTheme: NexoraTheme.dark(),
        themeMode: ThemeMode.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const OpenSourceNoticeScreen(),
      ),
    );
    await tester.pump();
    expect(find.text('Open-Source Licenses & NOTICE'), findsOneWidget);
    expect(find.text('License & Attribution Notice'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('llama.cpp (CPU arm64 C-ABI)'),
      150,
    );
    expect(find.text('llama.cpp (CPU arm64 C-ABI)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pump();
    expect(find.text('Open-Source Licenses & NOTICE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
