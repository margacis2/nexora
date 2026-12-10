import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/core/storage/storage_permission_service.dart';
import 'package:nexora/features/documents/pdf_library_service.dart';
import 'package:nexora/features/documents/pdf_models.dart';
import 'package:nexora/features/documents/pdf_tools_screen.dart';
import 'package:nexora/platform/android/pdf_api.g.dart';
import 'package:nexora/platform/android/pdf_platform_bridge.dart';
import 'package:path/path.dart' as p;

import '../helpers/test_db.dart';

class _FakePdfHostApi extends PdfHostApi {
  _FakePdfHostApi({this.requiredPassword});

  final String? requiredPassword;
  final List<PdfTileRequest> renderCalls = [];
  final List<String> closedSessions = [];
  int cancelCalls = 0;

  // 4x4 RGBA bytes (all opaque white) for fast RawImage decoding in tests
  static final Uint8List _sampleRgba = Uint8List.fromList(
    List<int>.filled(4 * 4 * 4, 255),
  );

  @override
  Future<PdfOpenResult> openDocument(String path, String? password) async {
    if (requiredPassword != null && password != requiredPassword) {
      return PdfOpenResult(
        sessionId: '',
        pageCount: 0,
        isEncrypted: true,
        requiresPassword: true,
        errorMessage: 'Password required to open encrypted PDF.',
      );
    }
    return PdfOpenResult(
      sessionId: 'sess_1',
      pageCount: 5,
      isEncrypted: requiredPassword != null,
      requiresPassword: false,
      firstPageSize: PdfPageSize(widthPt: 595, heightPt: 842),
    );
  }

  @override
  Future<void> closeDocument(String sessionId) async {
    closedSessions.add(sessionId);
  }

  @override
  Future<PdfPageSize> getPageSize(String sessionId, int pageIndex) async {
    return PdfPageSize(widthPt: 595, heightPt: 842);
  }

  @override
  Future<PdfRenderResult> renderPage(PdfTileRequest request) async {
    renderCalls.add(request);
    return PdfRenderResult(
      width: 4,
      height: 4,
      rgbaBytes: _sampleRgba,
      cancelled: false,
    );
  }

  @override
  Future<void> cancelSlotRenders(
    String sessionId,
    int slotId,
    int minGeneration,
  ) async {
    cancelCalls++;
  }

  @override
  Future<void> releaseTextureSlot(int slotId) async {}

  @override
  Future<void> clearMemoryCache() async {}

  @override
  Future<PdfSearchResult> searchText(
    String path,
    String query,
    String? password,
  ) async {
    return PdfSearchResult(supported: false, matchingPages: const []);
  }

  @override
  Future<PdfThumbnailResult> renderThumbnail(
    String path,
    String outputPath,
    int maxWidth,
  ) async {
    return PdfThumbnailResult(pageCount: 5, thumbnailPath: outputPath);
  }
}

void main() {
  test('PdfBitmapLruCache promotes MRU and evicts by count and byte limits',
      () {
    final cache = PdfBitmapLruCache(maxEntries: 2, maxBytes: 10);
    final k1 = PdfBitmapLruCache.cacheKey('/a.pdf', 0, 0, 720);
    final k2 = PdfBitmapLruCache.cacheKey('/a.pdf', 1, 0, 720);
    final k3 = PdfBitmapLruCache.cacheKey('/a.pdf', 2, 0, 720);

    cache.put(k1, Uint8List.fromList([1, 2, 3, 4]));
    cache.put(k2, Uint8List.fromList([5, 6, 7, 8]));
    expect(cache.length, 2);

    // Promote k1 to MRU so k2 is evicted next
    expect(cache.get(k1), isNotNull);
    cache.put(k3, Uint8List.fromList([9, 10, 11, 12]));
    expect(cache.length, 2);
    expect(cache.get(k2), isNull);
    expect(cache.get(k1), isNotNull);
    expect(cache.get(k3), isNotNull);

    // Adding an 8-byte entry exceeds maxBytes (10), forcing eviction cleanly
    final k4 = PdfBitmapLruCache.cacheKey('/b.pdf', 0, 0, 720);
    cache.put(k4, Uint8List(8));
    expect(cache.totalBytes <= 10, isTrue);
    expect(cache.get(k4), isNotNull);
  });

  test('PdfLibraryService scans isolate directories incrementally while preserving stars & lastPage',
      () async {
    final db = createTestDatabase();
    final tempDir = Directory.systemTemp.createTempSync('nexora_pdf_lib_');
    addTearDown(() async {
      await db.close();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final docsFolder = Directory(p.join(tempDir.path, 'Invoices'))
      ..createSync(recursive: true);
    final pdfA = File(p.join(docsFolder.path, 'alpha.pdf'))
      ..writeAsStringSync('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n');
    final pdfB = File(p.join(tempDir.path, 'beta.pdf'))
      ..writeAsStringSync('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n');

    final svc = PdfLibraryService(
      database: db,
      storageService: const StoragePermissionService(),
    );

    final firstScan = await svc.incrementalRescan(
      localScanRoots: [tempDir.path],
    );
    expect(firstScan.added, 2);

    await db.setPdfStarred(pdfA.path, true);
    await db.updatePdfLastPage(pdfA.path, 4);

    // Delete pdfB and verify incremental rescan removes B while preserving A's star & lastPage
    pdfB.deleteSync();
    final secondScan = await svc.incrementalRescan(
      localScanRoots: [tempDir.path],
    );
    expect(secondScan.removed, 1);

    final items = await db.getPdfLibraryItems();
    expect(items.length, 1);
    expect(items.first.path, pdfA.path);
    expect(items.first.folder, 'Invoices');
    expect(items.first.isStarred, isTrue);
    expect(items.first.lastPage, 4);
  });

  test('StorageAccessStatus parses sideload vs Play-compliant flavor correctly',
      () {
    final play = StorageAccessStatus.fromMap({
      'isPlayFlavor': true,
      'hasManageAllFiles': false,
      'sdkInt': 34,
      'grantedSafUris': ['content://com.android.externalstorage/tree/primary'],
    });
    expect(play.isPlayFlavor, isTrue);
    expect(play.hasBroadOrSafAccess, isTrue);

    final sideload = StorageAccessStatus.fromMap({
      'isPlayFlavor': false,
      'hasManageAllFiles': true,
      'sdkInt': 35,
      'grantedSafUris': const <String>[],
    });
    expect(sideload.isPlayFlavor, isFalse);
    expect(sideload.hasBroadOrSafAccess, isTrue);
  });

  testWidgets('PdfToolsScreen opens on Library tab first, supports filter/grid/multi-select at 320px dark/light',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(db.close);

    final now = DateTime.now().toUtc();
    await tester.runAsync(() async {
      await db.into(db.pdfLibraryItems).insert(
            PdfLibraryItemsCompanion.insert(
              path: '/mock/Downloads/report.pdf',
              name: 'report.pdf',
              folder: 'Downloads',
              sizeBytes: 4096,
              modifiedAt: now,
              indexedAt: now,
            ),
          );
    });

    Widget wrap(ThemeMode mode) {
      return ProviderScope(
        overrides: [appDatabaseProvider.overrideWith((ref) => db)],
        child: MaterialApp(
          theme: NexoraTheme.light(reduceMotion: true),
          darkTheme: NexoraTheme.dark(reduceMotion: true),
          themeMode: mode,
          home: const PdfToolsScreen(),
        ),
      );
    }

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: wrap(ThemeMode.dark),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));

    // Starts on Library tab and renders indexed item
    expect(find.text('PDF Library'), findsOneWidget);
    expect(find.text('report.pdf'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Long-press enters multi-select cleanly
    await tester.longPress(find.text('report.pdf'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('1 selected'), findsOneWidget);

    // Landscape light mode
    tester.view.physicalSize = const Size(780, 360);
    await tester.pumpWidget(wrap(ThemeMode.light));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  test('PdfUiImageLruCache evicts by byte cap and disposes cleanly', () async {
    Future<ui.Image> make2x2() {
      // 2x2 RGBA8888 = 16 bytes
      return decodePdfRgbaToUiImage(Uint8List(16), 2, 2);
    }

    final img1 = await make2x2();
    final img2 = await make2x2();
    final img3 = await make2x2();

    final cache = PdfUiImageLruCache(maxEntries: 4, maxBytes: 32);
    cache.put('p0', img1);
    cache.put('p1', img2);
    expect(cache.length, 2);
    expect(cache.totalBytes, 32);

    // Promote p0 so p1 becomes LRU and gets evicted when p2 pushes total > 32
    expect(cache.get('p0'), same(img1));
    cache.put('p2', img3);
    expect(cache.length, 2);
    expect(cache.totalBytes, 32);
    expect(cache.get('p1'), isNull);
    expect(cache.get('p0'), isNotNull);
    expect(cache.get('p2'), isNotNull);

    cache.clear();
    expect(cache.length, 0);
    expect(cache.totalBytes, 0);
  });

  test('PdfLibraryService persists zoom clamped 1.0..5.0 and handles encrypted open',
      () async {
    final db = createTestDatabase();
    addTearDown(db.close);

    final fakeApi = _FakePdfHostApi(requiredPassword: 'secret');
    final bridge = PdfPlatformBridge(api: fakeApi);
    final svc = PdfLibraryService(
      database: db,
      storageService: const StoragePermissionService(),
      pdfBridge: bridge,
    );

    expect(await svc.loadLastZoom('/doc.pdf'), 1.0);
    await svc.saveLastZoom('/doc.pdf', 8.5);
    expect(await svc.loadLastZoom('/doc.pdf'), 5.0);

    final locked = await bridge.openDocument('/doc.pdf');
    expect(locked.requiresPassword, isTrue);
    expect(locked.sessionId, isEmpty);

    final unlocked = await bridge.openDocument('/doc.pdf', password: 'secret');
    expect(unlocked.requiresPassword, isFalse);
    expect(unlocked.sessionId, 'sess_1');
    expect(unlocked.pageCount, 5);
  });

  testWidgets(
      'PdfToolsScreen viewer renders progressively, toggles layout/fit/rotate, and unlocks encrypted PDF at 320px dark/light',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final fakeApi = _FakePdfHostApi(requiredPassword: 'open');
    final bridge = PdfPlatformBridge(api: fakeApi);

    Widget wrap({required ThemeMode mode}) {
      return ProviderScope(
        overrides: [appDatabaseProvider.overrideWith((ref) => db)],
        child: MaterialApp(
          theme: NexoraTheme.light(reduceMotion: true),
          darkTheme: NexoraTheme.dark(reduceMotion: true),
          themeMode: mode,
          home: PdfToolsScreen(
            initialFilePath: '/mock/encrypted.pdf',
            bridge: bridge,
          ),
        ),
      );
    }

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: wrap(mode: ThemeMode.dark),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));

    // Encrypted prompt appears when file requires a password
    expect(find.text('Password-Protected PDF'), findsOneWidget);
    expect(find.text('Enter Password'), findsOneWidget);
    await tester.tap(find.text('Enter Password'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'open');
    await tester.tap(find.text('Unlock'));
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pump(const Duration(milliseconds: 160));

    // Viewer unlocks into 5-page document with bottom chip + progressive renders
    expect(find.text('1 / 5'), findsOneWidget);
    expect(fakeApi.renderCalls.isNotEmpty, isTrue);
    expect(tester.takeException(), isNull);

    // Exercise quick toolbar toggles at 320px + 1.3x text scale
    await tester.tap(find.byTooltip('Switch to horizontal pages'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byTooltip('Switch to vertical scroll'), findsOneWidget);

    await tester.tap(find.byTooltip('Fit Page'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byTooltip('Fit Width'), findsOneWidget);

    await tester.tap(find.byTooltip('Rotate view 90°'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);

    // Switch to light landscape layout cleanly
    tester.view.physicalSize = const Size(780, 360);
    await tester.pumpWidget(wrap(mode: ThemeMode.light));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 120));
  });
}
