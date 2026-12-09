import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/features/file_manager/file_manager_engine.dart';
import 'package:nexora/features/file_manager/file_manager_screen.dart';
import 'package:path/path.dart' as p;

import '../helpers/test_db.dart';

void main() {
  test('FileManagerEngine lists, computes sizes, searches, batch-renames & trash-restores cleanly',
      () async {
    final tempRoot = Directory.systemTemp.createTempSync('nexora_fm_test_');
    final supportDir = Directory(p.join(tempRoot.path, '_support'))..createSync();
    final workDir = Directory(p.join(tempRoot.path, 'work'))..createSync();
    addTearDown(() {
      if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
    });

    final docA = File(p.join(workDir.path, 'report_alpha.txt'))
      ..writeAsStringSync('same payload here');
    final docB = File(p.join(workDir.path, 'copy_alpha.txt'))
      ..writeAsStringSync('same payload here');
    final dotHidden = File(p.join(workDir.path, '.secret'))
      ..writeAsStringSync('hidden');
    final junkTmp = File(p.join(workDir.path, 'scratch.tmp'))
      ..writeAsStringSync('temp junk');
    final emptySub = Directory(p.join(workDir.path, 'empty_dir'))..createSync();
    expect(emptySub.existsSync(), isTrue);
    expect(dotHidden.existsSync(), isTrue);

    final visible = await FileManagerEngine.listDirectoryIsolate(
      dirPath: workDir.path,
      showHidden: false,
    );
    expect(visible.any((e) => e.name == '.secret'), isFalse);

    final withHidden = await FileManagerEngine.listDirectoryIsolate(
      dirPath: workDir.path,
      showHidden: true,
    );
    expect(withHidden.any((e) => e.name == '.secret'), isTrue);

    final folderBytes = await FileManagerEngine.computeFolderSizeIsolate(workDir.path);
    expect(folderBytes, greaterThan(40));

    final searchedDocs = await FileManagerEngine.searchIsolate(
      rootPath: workDir.path,
      query: 'alpha',
      typeFilter: 'documents',
    );
    expect(searchedDocs.length, 2);

    // Storage analyzer detects duplicates + junk + empty dir
    final report = await FileManagerEngine.analyzeStorageIsolate(workDir.path);
    expect(report.duplicateGroups.length, 1);
    expect(
      report.duplicateGroups.single.paths,
      containsAll([docA.path, docB.path]),
    );
    expect(
      report.junkPaths.any((j) => j.path == junkTmp.path),
      isTrue,
    );
    expect(
      report.junkPaths.any((j) => j.path == emptySub.path),
      isTrue,
    );

    // Batch rename + Recycle Bin restore roundtrip
    final renamed = await FileManagerEngine.batchRenameFiles(
      paths: [docB.path],
      prefix: 'bak_',
      appendSequence: true,
    );
    expect(renamed, 1);
    final renamedPath = p.join(workDir.path, 'bak_copy_alpha_1.txt');
    expect(File(renamedPath).existsSync(), isTrue);

    final trashed = await FileManagerEngine.moveToTrash(
      supportDir: supportDir,
      sourcePath: renamedPath,
    );
    expect(trashed, isNotNull);
    expect(File(renamedPath).existsSync(), isFalse);
    expect((await FileManagerEngine.loadTrashManifest(supportDir)).length, 1);

    await FileManagerEngine.restoreFromTrash(
      supportDir: supportDir,
      record: trashed!,
    );
    expect(File(renamedPath).existsSync(), isTrue);
    expect(await FileManagerEngine.loadTrashManifest(supportDir), isEmpty);
  });

  test('FileManagerEngine ZIP compress/extract works & rejects path traversal',
      () async {
    final tempRoot = Directory.systemTemp.createTempSync('nexora_zip_test_');
    addTearDown(() {
      if (tempRoot.existsSync()) tempRoot.deleteSync(recursive: true);
    });

    final srcFile = File(p.join(tempRoot.path, 'hello.txt'))
      ..writeAsStringSync('zip content');
    final zipPath = p.join(tempRoot.path, 'pack.zip');
    await FileManagerEngine.compressToZipIsolate(
      sourcePaths: [srcFile.path],
      destZipPath: zipPath,
    );
    expect(File(zipPath).existsSync(), isTrue);

    final outDir = p.join(tempRoot.path, 'out');
    final count = await FileManagerEngine.extractZipSafelyIsolate(
      zipPath: zipPath,
      destDirPath: outDir,
    );
    expect(count, 1);
    expect(File(p.join(outDir, 'hello.txt')).readAsStringSync(), 'zip content');

    // Malicious path traversal archive must be rejected
    final evilArch = Archive()
      ..addFile(ArchiveFile('../../evil.txt', 4, 'evil'.codeUnits));
    final evilZip = p.join(tempRoot.path, 'evil.zip');
    File(evilZip).writeAsBytesSync(ZipEncoder().encode(evilArch));
    expect(
      () => FileManagerEngine.extractZipSafelyIsolate(
        zipPath: evilZip,
        destDirPath: outDir,
      ),
      throwsFormatException,
    );
  });

  testWidgets('FileManagerScreen renders Dual Home & Browse at 320px dark/light & landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() => db.close());
    });

    Future<void> pumpSize(Size size, ThemeMode mode) async {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: NexoraTheme.light(),
            darkTheme: NexoraTheme.dark(),
            themeMode: mode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const FileManagerScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('File Manager'), findsOneWidget);
      expect(find.text('Categories'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await pumpSize(const Size(320, 640), ThemeMode.light);
    await pumpSize(const Size(320, 640), ThemeMode.dark);
    await pumpSize(const Size(800, 400), ThemeMode.dark);
  });
}
