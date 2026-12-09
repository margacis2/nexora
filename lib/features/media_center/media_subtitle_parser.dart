import 'dart:math' as math;
import 'dart:typed_data';

class SubtitleCue {
  const SubtitleCue({
    required this.start,
    required this.end,
    required this.text,
  });

  final Duration start;
  final Duration end;
  final String text;
}

class Mp4Chapter {
  const Mp4Chapter({
    required this.title,
    required this.start,
  });

  final String title;
  final Duration start;
}

/// Offline parser for `.srt`, `.vtt`, and `.ass`/`.ssa` subtitles with timing
/// offset lookup.
class NexoraSubtitleParser {
  const NexoraSubtitleParser._();

  static List<SubtitleCue> parse(String raw, String extension) {
    final cleanExt = extension.toLowerCase().replaceAll('.', '');
    if (cleanExt == 'ass' || cleanExt == 'ssa') {
      return _parseAss(raw);
    }
    return _parseSrtOrVtt(raw);
  }

  static SubtitleCue? activeCueAt(
    List<SubtitleCue> cues,
    Duration position, {
    Duration delay = Duration.zero,
  }) {
    final effective = position - delay;
    for (final c in cues) {
      if (effective >= c.start && effective <= c.end) {
        return c;
      }
    }
    return null;
  }

  static List<SubtitleCue> _parseSrtOrVtt(String raw) {
    final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final blocks = normalized.split(RegExp(r'\n\s*\n'));
    final result = <SubtitleCue>[];

    final timeRe = RegExp(
      r'(?:(\d{1,2}):)?(\d{1,2}):(\d{2})[.,](\d{1,3})\s*-->\s*(?:(\d{1,2}):)?(\d{1,2}):(\d{2})[.,](\d{1,3})',
    );

    for (final block in blocks) {
      final lines = block
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;
      if (lines.first.startsWith('WEBVTT') || lines.first.startsWith('NOTE')) {
        continue;
      }

      var timeIdx = -1;
      RegExpMatch? match;
      for (var i = 0; i < lines.length && i < 2; i++) {
        final m = timeRe.firstMatch(lines[i]);
        if (m != null) {
          timeIdx = i;
          match = m;
          break;
        }
      }
      if (match == null || timeIdx < 0 || timeIdx + 1 >= lines.length) continue;

      final start = _buildDuration(
        match.group(1),
        match.group(2)!,
        match.group(3)!,
        match.group(4)!,
      );
      final end = _buildDuration(
        match.group(5),
        match.group(6)!,
        match.group(7)!,
        match.group(8)!,
      );
      final text = lines
          .sublist(timeIdx + 1)
          .join('\n')
          .replaceAll(RegExp(r'<[^>]+>'), '')
          .trim();
      if (text.isNotEmpty && end > start) {
        result.add(SubtitleCue(start: start, end: end, text: text));
      }
    }
    return result;
  }

  static List<SubtitleCue> _parseAss(String raw) {
    final result = <SubtitleCue>[];
    final dialogueRe = RegExp(
      r'^Dialogue:\s*[^,]*,\s*(\d+):(\d{2}):(\d{2})\.(\d{1,3}),\s*(\d+):(\d{2}):(\d{2})\.(\d{1,3}),[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,[^,]*,(.*)$',
    );

    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      final m = dialogueRe.firstMatch(line);
      if (m == null) continue;

      // ASS centiseconds (.cc) -> multiply by 10 for ms
      final sMs = m.group(4)!.length == 2
          ? int.parse(m.group(4)!) * 10
          : int.parse(m.group(4)!.padRight(3, '0'));
      final eMs = m.group(8)!.length == 2
          ? int.parse(m.group(8)!) * 10
          : int.parse(m.group(8)!.padRight(3, '0'));

      final start = Duration(
        hours: int.parse(m.group(1)!),
        minutes: int.parse(m.group(2)!),
        seconds: int.parse(m.group(3)!),
        milliseconds: sMs,
      );
      final end = Duration(
        hours: int.parse(m.group(5)!),
        minutes: int.parse(m.group(6)!),
        seconds: int.parse(m.group(7)!),
        milliseconds: eMs,
      );

      final text = m
          .group(9)!
          .replaceAll(RegExp(r'\{[^}]*\}'), '')
          .replaceAll(r'\N', '\n')
          .replaceAll(r'\n', '\n')
          .trim();
      if (text.isNotEmpty && end > start) {
        result.add(SubtitleCue(start: start, end: end, text: text));
      }
    }
    return result;
  }

  static Duration _buildDuration(
    String? hoursStr,
    String minStr,
    String secStr,
    String msStr,
  ) {
    final h = hoursStr == null ? 0 : int.parse(hoursStr);
    final m = int.parse(minStr);
    final s = int.parse(secStr);
    final ms = int.parse(msStr.padRight(3, '0').substring(0, 3));
    return Duration(hours: h, minutes: m, seconds: s, milliseconds: ms);
  }
}

/// Lightweight parser scanning MP4 `chpl` Nero-chapter boxes when available.
class Mp4ChapterParser {
  const Mp4ChapterParser._();

  static List<Mp4Chapter> extractFromHeaderBytes(Uint8List bytes) {
    // Scan for ASCII 'chpl' atom signature
    for (var i = 4; i <= bytes.length - 12; i++) {
      if (bytes[i] == 0x63 &&
          bytes[i + 1] == 0x68 &&
          bytes[i + 2] == 0x70 &&
          bytes[i + 3] == 0x6C) {
        final boxSize =
            ByteData.sublistView(bytes, i - 4, i).getUint32(0, Endian.big);
        if (boxSize < 16 || i - 4 + boxSize > bytes.length) continue;
        // FullBox: version(1) + flags(3) + reserved(1..4)
        var pos = i + 4 + 4; // skip version+flags
        final version = bytes[i + 4];
        if (version == 1) pos += 4;
        if (pos >= bytes.length) continue;
        final count = bytes[pos++];
        final chapters = <Mp4Chapter>[];
        for (var c = 0; c < count && pos + 9 <= i - 4 + boxSize; c++) {
          // 100ns units (uint64 BE) -> milliseconds = val / 10000
          final hi = ByteData.sublistView(bytes, pos, pos + 4)
              .getUint32(0, Endian.big);
          final lo = ByteData.sublistView(bytes, pos + 4, pos + 8)
              .getUint32(0, Endian.big);
          pos += 8;
          final ticks100ns = (hi * 4294967296) + lo;
          final titleLen = bytes[pos++];
          final safeEnd = math.min(pos + titleLen, i - 4 + boxSize);
          final title = String.fromCharCodes(bytes.sublist(pos, safeEnd));
          pos = safeEnd;
          chapters.add(
            Mp4Chapter(
              title: title.isEmpty ? 'Chapter ${c + 1}' : title,
              start: Duration(milliseconds: ticks100ns ~/ 10000),
            ),
          );
        }
        if (chapters.isNotEmpty) return chapters;
      }
    }
    return const [];
  }
}
