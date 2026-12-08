import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nexora/app/app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('full app launches cleanly on target runtime', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: NexoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('NEXORA'), findsOneWidget);
    expect(find.text('Explore'), findsWidgets);
    expect(find.text('Search'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);
  });
}
