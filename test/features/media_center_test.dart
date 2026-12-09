import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/app/providers/core_providers.dart';
import 'package:nexora/app/theme/nexora_theme.dart';
import 'package:nexora/core/database/app_database.dart';
import 'package:nexora/features/media_center/media_center_screen.dart';
import 'package:nexora/features/media_center/media_queue_logic.dart';
import 'package:nexora/features/media_center/media_subtitle_parser.dart';

import '../helpers/test_db.dart';

void main() {
  test('MediaQueueEngine handles next/prev, repeat modes, shuffle, reorder & A-B repeat',
      () {
    expect(
      MediaQueueEngine.nextIndex(
        currentIndex: 2,
        length: 3,
        shuffle: false,
        repeat: MediaRepeatMode.off,
      ),
      isNull,
    );
    expect(
      MediaQueueEngine.nextIndex(
        currentIndex: 2,
        length: 3,
        shuffle: false,
        repeat: MediaRepeatMode.all,
      ),
      0,
    );
    expect(
      MediaQueueEngine.nextIndex(
        currentIndex: 1,
        length: 3,
        shuffle: false,
        repeat: MediaRepeatMode.one,
      ),
      1,
    );
    final shuf = MediaQueueEngine.nextIndex(
      currentIndex: 0,
      length: 4,
      shuffle: true,
      repeat: MediaRepeatMode.off,
      random: math.Random(1),
    );
    expect(shuf, isNot(equals(0)));

    expect(
      MediaQueueEngine.previousIndex(
        currentIndex: 0,
        length: 4,
        repeat: MediaRepeatMode.all,
      ),
      3,
    );

    // Reorder: move track 0 after track 2 while track 1 is playing -> currentIndex moves to 0
    final r1 = MediaQueueEngine.reorderQueue(['A', 'B', 'C'], 1, 0, 2);
    expect(r1.items, ['B', 'C', 'A']);
    expect(r1.currentIndex, 0);

    // Move currently playing item 0 to index 2 -> currentIndex moves to 2
    final r2 = MediaQueueEngine.reorderQueue(['A', 'B', 'C'], 0, 0, 2);
    expect(r2.items, ['B', 'C', 'A']);
    expect(r2.currentIndex, 2);

    // A-B repeat bounds
    expect(
      MediaQueueEngine.shouldLoopAb(
        position: const Duration(seconds: 15),
        pointA: const Duration(seconds: 5),
        pointB: const Duration(seconds: 12),
      ),
      isTrue,
    );
    expect(
      MediaQueueEngine.shouldLoopAb(
        position: const Duration(seconds: 10),
        pointA: const Duration(seconds: 5),
        pointB: const Duration(seconds: 12),
      ),
      isFalse,
    );
  });

  test('NexoraSubtitleParser parses SRT, VTT, ASS with delay & Mp4ChapterParser parses chpl',
      () {
    const srt = '''
1
00:00:01,000 --> 00:00:03,000
Hello <i>World</i>

2
00:00:04,500 --> 00:00:06,000
Second cue
''';
    final srtCues = NexoraSubtitleParser.parse(srt, 'srt');
    expect(srtCues.length, 2);
    expect(srtCues.first.text, 'Hello World');
    expect(
      NexoraSubtitleParser.activeCueAt(
        srtCues,
        const Duration(milliseconds: 2000),
      )?.text,
      'Hello World',
    );
    expect(
      NexoraSubtitleParser.activeCueAt(
        srtCues,
        const Duration(milliseconds: 3500),
        delay: const Duration(seconds: 1),
      )?.text,
      'Hello World',
    );

    const vtt = '''
WEBVTT

00:01.000 --> 00:02.500
Line one
''';
    expect(NexoraSubtitleParser.parse(vtt, 'vtt').single.text, 'Line one');

    const ass =
        'Dialogue: 0,0:00:05.00,0:00:08.50,Default,,0,0,0,,{\\an8}Intro\\NTitle';
    final assCues = NexoraSubtitleParser.parse(ass, 'ass');
    expect(assCues.length, 1);
    expect(assCues.single.text, 'Intro\nTitle');

    // Construct synthetic Nero 'chpl' box: size(4) 'chpl'(4) ver/flags(4) res(4) count(1) ts(8) len(1) "Intro"
    final titleBytes = 'Intro'.codeUnits;
    final boxSize = 4 + 4 + 4 + 4 + 1 + 8 + 1 + titleBytes.length;
    final hdr = ByteData(boxSize);
    hdr.setUint32(0, boxSize, Endian.big);
    final raw = hdr.buffer.asUint8List();
    raw.setRange(4, 8, 'chpl'.codeUnits);
    raw[8] = 1; // version 1 -> 4-byte extra header
    raw[16] = 1; // 1 chapter
    // 20_000_000 ticks = 2000 ms
    ByteData.sublistView(raw, 17, 25).setUint32(4, 20000000, Endian.big);
    raw[25] = titleBytes.length;
    raw.setRange(26, 26 + titleBytes.length, titleBytes);

    final chapters = Mp4ChapterParser.extractFromHeaderBytes(raw);
    expect(chapters.length, 1);
    expect(chapters.single.title, 'Intro');
    expect(chapters.single.start, const Duration(milliseconds: 2000));
  });

  testWidgets(
      'MediaCenterScreen separates Videos/Music, preserves Drift favorites, and renders at 320px/landscape',
      (tester) async {
    final db = createTestDatabase();
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(() => db.close());
    });

    await tester.runAsync(() async {
      await db.syncMediaLibraryKind('video', [
        MediaLibraryItemsCompanion.insert(
          uri: 'content://media/external/video/1',
          path: '/storage/emulated/0/Movies/Clip.mp4',
          kind: 'video',
          title: 'Clip.mp4',
          folderId: const Value('movies'),
          folderName: const Value('Movies'),
          durationMs: const Value(60000),
          modifiedAt: DateTime.now().toUtc(),
          indexedAt: DateTime.now().toUtc(),
        ),
      ]);
      await db.syncMediaLibraryKind('audio', [
        MediaLibraryItemsCompanion.insert(
          uri: 'content://media/external/audio/1',
          path: '/storage/emulated/0/Music/TrackOne.mp3',
          kind: 'audio',
          title: 'Track One',
          artist: const Value('NEXORA Artist'),
          album: const Value('Debut LP'),
          durationMs: const Value(180000),
          modifiedAt: DateTime.now().toUtc(),
          indexedAt: DateTime.now().toUtc(),
        ),
      ]);
      await db.setMediaFavorite('content://media/external/audio/1', true);
    });

    await tester.binding.setSurfaceSize(const Size(320, 640));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: NexoraTheme.light(),
          darkTheme: NexoraTheme.dark(),
          themeMode: ThemeMode.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const MediaCenterScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Clip.mp4'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch to Folders view
    await tester.tap(find.text('Folders'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Movies'), findsOneWidget);

    // Switch to Music tab
    await tester.tap(find.text('Music'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Track One'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Artists'), findsOneWidget);
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);

    await tester.ensureVisible(find.text('Favorites'));
    await tester.tap(find.text('Favorites'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Track One'), findsOneWidget);

    // Landscape responsive check
    await tester.binding.setSurfaceSize(const Size(800, 400));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 40));
  });
}
