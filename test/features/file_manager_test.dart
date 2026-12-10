import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/storage/storage_permission_service.dart';
import 'package:nexora/features/file_manager/file_manager_controller.dart';
import 'package:nexora/features/file_manager/file_manager_models.dart';
import 'package:nexora/features/file_manager/file_manager_screen.dart';
import 'package:nexora/features/file_manager/remote_storage_provider.dart';
import 'package:nexora/platform/android/file_api.g.dart';
import 'package:path/path.dart' as p;

import '../helpers/test_db.dart';

class _FakeFileServiceHostApi extends FileServiceHostApi {
  final List<FileJobSpec> enqueuedJobs = [];
  final List<String> cancelledSearches = [];

  final List<NativeFileEntry> mockEntries = [
    NativeFileEntry(
      path: '/storage/emulated/0/Documents',
      name: 'Documents',
      extension: '',
      isDirectory: true,
      isHidden: false,
      isSymlink: false,
      isRestricted: false,
      sizeBytes: 0,
      modifiedMs: 1700000000000,
      mimeType: 'inode/directory',
      kind: FileEntryKind.directory,
      childCount: 4,
    ),
    NativeFileEntry(
      path: '/storage/emulated/0/photo_📸.jpg',
      name: 'photo_📸.jpg',
      extension: 'jpg',
      isDirectory: false,
      isHidden: false,
      isSymlink: false,
      isRestricted: false,
      sizeBytes: 204800,
      modifiedMs: 1700000100000,
      mimeType: 'image/jpeg',
      kind: FileEntryKind.image,
    ),
    NativeFileEntry(
      path: '/storage/emulated/0/.secret',
      name: '.secret',
      extension: '',
      isDirectory: false,
      isHidden: true,
      isSymlink: false,
      isRestricted: false,
      sizeBytes: 64,
      modifiedMs: 1700000200000,
      mimeType: 'text/plain',
      kind: FileEntryKind.other,
    ),
  ];

  @override
  Future<StorageHomeSnapshot> getHomeSnapshot(bool includeCategoryCounts) async {
    return StorageHomeSnapshot(
      volumes: [
        StorageVolumeInfo(
          id: 'primary',
          label: 'Internal Storage',
          rootPath: '/storage/emulated/0',
          totalBytes: 64 * 1024 * 1024 * 1024,
          freeBytes: 32 * 1024 * 1024 * 1024,
          usedBytes: 32 * 1024 * 1024 * 1024,
          isRemovable: false,
          isWritable: true,
        ),
        StorageVolumeInfo(
          id: 'sd_1',
          label: 'SD Card',
          rootPath: '/storage/1234-ABCD',
          totalBytes: 128 * 1024 * 1024 * 1024,
          freeBytes: 100 * 1024 * 1024 * 1024,
          usedBytes: 28 * 1024 * 1024 * 1024,
          isRemovable: true,
          isWritable: false,
        ),
      ],
      internalRoot: '/storage/emulated/0',
      downloadsDir: '/storage/emulated/0/Download',
      dcimDir: '/storage/emulated/0/DCIM',
      documentsDir: '/storage/emulated/0/Documents',
      picturesDir: '/storage/emulated/0/Pictures',
      whatsappMediaDir: '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media',
      categoryCounts: {
        'images': 120,
        'videos': 14,
        'audio': 42,
        'documents': 19,
        'downloads': 8,
        'apks': 2,
        'archives': 3,
        'recent': 11,
        'large': 1,
      },
      categorySizes: {
        'images': 240 * 1024 * 1024,
        'videos': 900 * 1024 * 1024,
        'audio': 120 * 1024 * 1024,
        'documents': 24 * 1024 * 1024,
        'downloads': 88 * 1024 * 1024,
        'apks': 44 * 1024 * 1024,
        'archives': 19 * 1024 * 1024,
        'recent': 64 * 1024 * 1024,
        'large': 310 * 1024 * 1024,
      },
    );
  }

  @override
  Future<DirectoryPageResult> listDirectoryChunk(
    DirectoryPageRequest request,
  ) async {
    if (request.path.contains('Android/data')) {
      return DirectoryPageResult(
        entries: const [],
        totalCount: 0,
        hasMore: false,
        isRestricted: true,
        restrictionReason: 'Scoped storage restricts Android/data.',
        nextOffset: 0,
        permissionMissing: false,
      );
    }
    final filtered = sortAndFilterEntries(
      mockEntries,
      sortBy: request.sortBy,
      ascending: request.ascending,
      foldersFirst: request.foldersFirst,
      showHidden: request.showHidden,
      filterKind: request.filterKind,
    );
    return DirectoryPageResult(
      entries: filtered,
      totalCount: filtered.length,
      hasMore: false,
      isRestricted: false,
      nextOffset: filtered.length,
      permissionMissing: false,
    );
  }

  @override
  Future<List<NativeFileEntry>> listCategoryItems(
    String categoryKey,
    int limit,
  ) async {
    return mockEntries.where((e) => !e.isDirectory).toList();
  }

  @override
  Future<FileSearchResult> searchFiles(FileSearchRequest request) async {
    final matches = mockEntries
        .where(
          (e) => e.name.toLowerCase().contains(request.query.toLowerCase()),
        )
        .toList();
    return FileSearchResult(
      searchId: request.searchId,
      matches: matches,
      scannedCount: 3,
      cancelled: false,
      truncated: false,
    );
  }

  @override
  Future<void> cancelSearch(String searchId) async {
    cancelledSearches.add(searchId);
  }

  @override
  Future<String> enqueueJob(FileJobSpec spec) async {
    enqueuedJobs.add(spec);
    return spec.jobId;
  }

  @override
  Future<List<TrashEntryRecord>> listTrash(String trashRootPath) async {
    return [
      TrashEntryRecord(
        id: 't1',
        originalPath: '/storage/emulated/0/old.txt',
        trashedPath: '/data/trash/t1__old.txt',
        name: 'old.txt',
        isDirectory: false,
        sizeBytes: 128,
        deletedAtMs: DateTime.now().millisecondsSinceEpoch - 3600 * 1000,
        expiresAtMs: DateTime.now().millisecondsSinceEpoch + 29 * 86400000,
      ),
    ];
  }

  @override
  Future<int> purgeExpiredTrash(String trashRootPath, int nowMs) async => 0;

  @override
  Future<FileThumbnailResult> loadFileThumbnail(
    String path,
    int maxSizePx,
  ) async {
    return FileThumbnailResult();
  }

  @override
  Future<StorageAnalyzeResult> analyzeStorage(
    String rootPath,
    String? analyzeId,
  ) async {
    return StorageAnalyzeResult(
      largestFiles: [mockEntries[1]],
      largestFolders: [mockEntries[0]],
      duplicates: [
        DuplicateGroupInfo(
          sha256Hex: 'deadbeef',
          sizeBytes: 204800,
          files: [mockEntries[1], mockEntries[1]],
        ),
      ],
      junkFiles: [mockEntries[2]],
      totalReclaimableBytes: 204864,
      cancelled: false,
    );
  }
}

void main() {
  test('Conflict resolution handles replace, skip, and keepBoth extensions cleanly',
      () {
    final existing = <String>{
      p.normalize('/dir/photo.jpg'),
      p.normalize('/dir/photo (1).jpg'),
    };
    bool exists(String c) => existing.contains(p.normalize(c));

    expect(
      resolveConflictTargetPath(
        desiredPath: '/dir/photo.jpg',
        policy: FileConflictPolicy.skip,
        existsCheck: exists,
      ),
      isNull,
    );
    expect(
      resolveConflictTargetPath(
        desiredPath: '/dir/photo.jpg',
        policy: FileConflictPolicy.replace,
        existsCheck: exists,
      ),
      '/dir/photo.jpg',
    );
    expect(
      resolveConflictTargetPath(
        desiredPath: '/dir/photo.jpg',
        policy: FileConflictPolicy.keepBoth,
        existsCheck: exists,
      ),
      p.join('/dir', 'photo (2).jpg'),
    );
    expect(
      resolveConflictTargetPath(
        desiredPath: '/dir/fresh.png',
        policy: FileConflictPolicy.ask,
        existsCheck: exists,
      ),
      '/dir/fresh.png',
    );
  });

  test('Trash expiry checks 30-day retention & Zip-Slip rejects traversal', () {
    final now = 1700000000000;
    final fresh = TrashEntryRecord(
      id: '1',
      originalPath: '/a/x.txt',
      trashedPath: '/t/x.txt',
      name: 'x.txt',
      isDirectory: false,
      sizeBytes: 10,
      deletedAtMs: now,
      expiresAtMs: now + kTrashRetentionMs,
    );
    expect(isTrashEntryExpired(fresh, now + kTrashRetentionMs - 1000), isFalse);
    expect(isTrashEntryExpired(fresh, now + kTrashRetentionMs), isTrue);

    final dest = Directory.systemTemp.path;
    expect(isZipSlipUnsafe('../outside.txt', dest), isTrue);
    expect(isZipSlipUnsafe('nested/../../escape.sh', dest), isTrue);
    expect(isZipSlipUnsafe('sub/ok.txt', dest), isFalse);
  });

  test('Breadcrumbs, sort/filter, self-move guard, case collision & queue coordinator work',
      () {
    final crumbs = buildPathBreadcrumbs(
      '/storage/emulated/0/Download/Work',
      rootPath: '/storage/emulated/0',
    );
    expect(crumbs.map((e) => e.label).toList(), ['0', 'Download', 'Work']);

    expect(
      isInvalidSelfOrSubfolderOperation(
        sourcePath: '/storage/emulated/0/Docs',
        destDirPath: '/storage/emulated/0/Docs/Sub',
        isMove: false,
      ),
      isTrue,
    );
    expect(
      isInvalidSelfOrSubfolderOperation(
        sourcePath: '/storage/emulated/0/Docs/a.txt',
        destDirPath: '/storage/emulated/0/Docs',
        isMove: true,
      ),
      isTrue,
    );
    expect(
      isCaseCollisionInFolder('README.md', const ['readme.md', 'notes.txt']),
      isTrue,
    );

    final entries = [
      NativeFileEntry(
        path: '/b.txt',
        name: 'b.txt',
        extension: 'txt',
        isDirectory: false,
        isHidden: false,
        isSymlink: false,
        isRestricted: false,
        sizeBytes: 100,
        modifiedMs: 1,
        mimeType: 'text/plain',
        kind: FileEntryKind.document,
      ),
      NativeFileEntry(
        path: '/aDir',
        name: 'aDir',
        extension: '',
        isDirectory: true,
        isHidden: false,
        isSymlink: false,
        isRestricted: false,
        sizeBytes: 0,
        modifiedMs: 2,
        mimeType: 'inode/directory',
        kind: FileEntryKind.directory,
      ),
      NativeFileEntry(
        path: '/.hidden',
        name: '.hidden',
        extension: '',
        isDirectory: false,
        isHidden: true,
        isSymlink: false,
        isRestricted: false,
        sizeBytes: 10,
        modifiedMs: 3,
        mimeType: 'text/plain',
        kind: FileEntryKind.other,
      ),
    ];

    final visible = sortAndFilterEntries(
      entries,
      sortBy: FileSortField.name,
      ascending: true,
      foldersFirst: true,
      showHidden: false,
    );
    expect(visible.map((e) => e.name).toList(), ['aDir', 'b.txt']);

    final queue = FileOperationQueueCoordinator();
    final spec = FileJobSpec(
      jobId: 'j1',
      type: FileOperationType.copy,
      sourcePaths: ['/a'],
      destinationPath: '/b',
      conflictPolicy: FileConflictPolicy.ask,
      applyConflictToAll: false,
    );
    queue.enqueue(spec);
    expect(queue.nextRunnable()?.spec.jobId, 'j1');
    queue.pause('j1');
    expect(queue.items.first.state, FileJobState.paused);
    queue.resume('j1');
    expect(queue.items.first.state, FileJobState.running);
    queue.cancel('j1');
    expect(queue.items.first.state, FileJobState.cancelled);

    expect(RemoteStorageRegistry().hasAnyProvider, isFalse);
  });

  test('FileManagerController manages selection, search, paste & favorites via bridge',
      () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final fakeApi = _FakeFileServiceHostApi();
    final bridge = FileServiceBridge(api: fakeApi);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        storagePermissionServiceProvider
            .overrideWithValue(const StoragePermissionService()),
        fileServiceBridgeProvider.overrideWithValue(bridge),
      ],
    );
    addTearDown(container.dispose);

    final sub = container.listen(fileManagerControllerProvider, (_, _) {});
    addTearDown(sub.close);
    final ctrl = container.read(fileManagerControllerProvider.notifier);

    await ctrl.initialize();
    var state = container.read(fileManagerControllerProvider);
    expect(state.tabs.length, 2);
    expect(state.activeTab?.entries.length, 2); // hidden .secret omitted

    ctrl.selectAllInActiveTab();
    state = container.read(fileManagerControllerProvider);
    expect(state.selectedPaths.length, 2);
    ctrl.invertSelectionInActiveTab();
    state = container.read(fileManagerControllerProvider);
    expect(state.selectedPaths, isEmpty);

    ctrl.toggleSelect('/storage/emulated/0/photo_📸.jpg');
    ctrl.stageClipboard(FileClipboardMode.copy);
    state = container.read(fileManagerControllerProvider);
    expect(state.clipboard.isNotEmpty, isTrue);

    final err = await ctrl.pasteClipboardInto('/storage/emulated/0/Download');
    expect(err, isNull);
    expect(fakeApi.enqueuedJobs.length, 1);

    await ctrl.toggleFavorite('/storage/emulated/0/Documents');
    state = container.read(fileManagerControllerProvider);
    expect(state.favorites, contains('/storage/emulated/0/Documents'));
  });

  testWidgets(
      'FileManagerScreen renders Home, Browse, Search, Clean & Trash at 320px/1.3x dark/light & landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final fakeApi = _FakeFileServiceHostApi();
    final bridge = FileServiceBridge(api: fakeApi);

    Widget wrap({required ThemeMode mode}) {
      return ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => db),
          fileServiceBridgeProvider.overrideWith((ref) => bridge),
        ],
        child: MaterialApp(
          theme: NexoraTheme.light(reduceMotion: true),
          darkTheme: NexoraTheme.dark(reduceMotion: true),
          themeMode: mode,
          home: const FileManagerScreen(),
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
    await tester.pump(const Duration(milliseconds: 80));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('File Manager'), findsOneWidget);
    expect(find.text('Internal Storage'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch across Browse, Search, Clean, and Trash tabs cleanly
    await tester.tap(find.text('Browse'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('photo_📸.jpg'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Long-press enters multi-select with Copy/Move/Delete/Share/Zip bar
    await tester.longPress(find.text('photo_📸.jpg'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear Selection'));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Search'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Search Everything'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Clean'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Storage Analyzer & Junk Cleaner'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Trash'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('old.txt'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Landscape light mode
    tester.view.physicalSize = const Size(780, 360);
    await tester.pumpWidget(wrap(mode: ThemeMode.light));
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 80));
  });
}
