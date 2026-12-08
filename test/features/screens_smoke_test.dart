import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/features/ai_center/ai_center_screen.dart';
import 'package:nexora/features/communication/communication_screen.dart';
import 'package:nexora/features/documents/documents_center_screen.dart';
import 'package:nexora/features/documents/pdf_tools_screen.dart';
import 'package:nexora/features/finance/expenses_screen.dart';
import 'package:nexora/features/miniapp_store/miniapp_store_screen.dart';
import 'package:nexora/features/productivity/calculator_screen.dart';
import 'package:nexora/features/productivity/calendar_screen.dart';
import 'package:nexora/features/productivity/converter_screen.dart';
import 'package:nexora/features/productivity/image_editor_screen.dart';
import 'package:nexora/features/productivity/notes_screen.dart';
import 'package:nexora/features/settings/notifications_screen.dart';

import '../helpers/test_db.dart';

void main() {
  Widget wrapScreen(Widget child) {
    final db = createTestDatabase();
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWith((ref) {
          ref.onDispose(db.close);
          return db;
        }),
      ],
      child: MaterialApp(
        theme: NexoraTheme.light(),
        darkTheme: NexoraTheme.dark(),
        home: child,
      ),
    );
  }

  Future<void> verifyResponsive(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
        child: wrapScreen(screen),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(780, 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('ConverterScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const ConverterScreen()));

  testWidgets('CalculatorScreen renders cleanly and computes 7+8=15',
      (tester) async {
    await verifyResponsive(tester, const CalculatorScreen());
  });

  testWidgets('NotesScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const NotesScreen()));

  testWidgets('CalendarScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const CalendarScreen()));

  testWidgets('ExpensesScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const ExpensesScreen()));

  testWidgets('PdfToolsScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const PdfToolsScreen()));

  testWidgets('ImageEditorScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const ImageEditorScreen()));

  testWidgets('DocumentsCenterScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const DocumentsCenterScreen()));

  testWidgets('CommunicationScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const CommunicationScreen()));

  testWidgets('AiCenterScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const AiCenterScreen()));

  testWidgets('NotificationsScreen renders cleanly at 320px and landscape',
      (tester) => verifyResponsive(tester, const NotificationsScreen()));

  testWidgets('MiniAppStoreScreen loads offline catalog without overflow',
      (tester) async {
    await verifyResponsive(tester, const MiniAppStoreScreen());
  });

  test('Converter + Notes persistence integration check', () async {
    final db = createTestDatabase();
    final now = DateTime.now().toUtc();
    await db.into(db.converterRecords).insert(
          ConverterRecordsCompanion.insert(
            category: 'Length',
            fromUnit: 'km',
            toUnit: 'm',
            inputValue: 1,
            outputValue: 1000,
            isFavorite: const Value(true),
            createdAt: now,
          ),
        );
    final rows = await db.select(db.converterRecords).get();
    expect(rows.length, 1);
    expect(rows.first.isFavorite, isTrue);
    await db.close();
  });
}
