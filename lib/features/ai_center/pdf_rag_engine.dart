import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class RagChunk {
  const RagChunk({
    required this.docId,
    required this.docName,
    required this.pageNumber,
    required this.chunkIndex,
    required this.text,
  });

  final String docId;
  final String docName;
  final int pageNumber;
  final int chunkIndex;
  final String text;

  Map<String, dynamic> toJson() => {
        'docId': docId,
        'docName': docName,
        'pageNumber': pageNumber,
        'chunkIndex': chunkIndex,
        'text': text,
      };

  factory RagChunk.fromJson(Map<String, dynamic> m) => RagChunk(
        docId: (m['docId'] as String?) ?? '',
        docName: (m['docName'] as String?) ?? '',
        pageNumber: (m['pageNumber'] as num?)?.toInt() ?? 1,
        chunkIndex: (m['chunkIndex'] as num?)?.toInt() ?? 0,
        text: (m['text'] as String?) ?? '',
      );
}

class IndexedRagDocument {
  const IndexedRagDocument({
    required this.id,
    required this.name,
    required this.sourcePath,
    required this.pageCount,
    required this.isScannedLikely,
    required this.chunks,
    required this.indexedAt,
  });

  final String id;
  final String name;
  final String sourcePath;
  final int pageCount;
  final bool isScannedLikely;
  final List<RagChunk> chunks;
  final DateTime indexedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sourcePath': sourcePath,
        'pageCount': pageCount,
        'isScannedLikely': isScannedLikely,
        'chunks': chunks.map((c) => c.toJson()).toList(growable: false),
        'indexedAt': indexedAt.toUtc().toIso8601String(),
      };

  factory IndexedRagDocument.fromJson(Map<String, dynamic> m) =>
      IndexedRagDocument(
        id: (m['id'] as String?) ?? '',
        name: (m['name'] as String?) ?? '',
        sourcePath: (m['sourcePath'] as String?) ?? '',
        pageCount: (m['pageCount'] as num?)?.toInt() ?? 1,
        isScannedLikely: (m['isScannedLikely'] as bool?) ?? false,
        chunks: (m['chunks'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RagChunk.fromJson)
            .toList(growable: false),
        indexedAt: DateTime.tryParse((m['indexedAt'] as String?) ?? '') ??
            DateTime.now().toUtc(),
      );
}

class RagRetrievedHit {
  const RagRetrievedHit({required this.chunk, required this.score});
  final RagChunk chunk;
  final double score;
}

/// Page-aware PDF content-stream parser (with FlateDecode decompression)
/// + local BM25 chunk retrieval & persistence for grounded citations.
class PdfRagEngine {
  const PdfRagEngine._();

  static Future<Directory> _indexDir() async {
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'ai_rag_docs'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<List<IndexedRagDocument>> loadDocuments() async {
    try {
      final dir = await _indexDir();
      final out = <IndexedRagDocument>[];
      for (final ent in dir.listSync()) {
        if (ent is File && ent.path.endsWith('.json')) {
          try {
            final map =
                jsonDecode(await ent.readAsString()) as Map<String, dynamic>;
            out.add(IndexedRagDocument.fromJson(map));
          } catch (_) {}
        }
      }
      out.sort((a, b) => b.indexedAt.compareTo(a.indexedAt));
      return out;
    } catch (_) {
      return const [];
    }
  }

  static Future<void> deleteDocument(String docId) async {
    final dir = await _indexDir();
    final f = File(p.join(dir.path, '$docId.json'));
    if (await f.exists()) await f.delete();
  }

  static Future<IndexedRagDocument> indexFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Document not found', filePath);
    }
    final name = p.basename(filePath);
    final ext = p.extension(filePath).toLowerCase();
    final id = 'doc_${DateTime.now().millisecondsSinceEpoch}';

    late final List<({int page, String text})> pages;
    var isScanned = false;

    if (ext == '.pdf') {
      final bytes = await file.readAsBytes();
      final parsed = extractPdfPages(bytes);
      pages = parsed.pages;
      isScanned = parsed.isScannedLikely;
    } else {
      final text = await file.readAsString();
      pages = [(page: 1, text: text)];
    }

    final chunks = <RagChunk>[];
    var idx = 0;
    for (final pg in pages) {
      final pageChunks = _chunkText(pg.text, chunkSize: 700, overlap: 120);
      for (final c in pageChunks) {
        chunks.add(
          RagChunk(
            docId: id,
            docName: name,
            pageNumber: pg.page,
            chunkIndex: idx++,
            text: c,
          ),
        );
      }
    }

    final doc = IndexedRagDocument(
      id: id,
      name: name,
      sourcePath: filePath,
      pageCount: pages.isEmpty ? 1 : pages.length,
      isScannedLikely: isScanned,
      chunks: chunks,
      indexedAt: DateTime.now().toUtc(),
    );

    final dir = await _indexDir();
    final out = File(p.join(dir.path, '$id.json'));
    await out.writeAsString(jsonEncode(doc.toJson()), flush: true);
    return doc;
  }

  /// Extracts per-page Unicode text from a PDF byte buffer by parsing indirect
  /// objects, `/FlateDecode` streams, and `BT ... ET` text operators (`Tj`, `TJ`).
  static ({List<({int page, String text})> pages, bool isScannedLikely})
      extractPdfPages(List<int> bytes) {
    final latin = latin1.decode(bytes);
    final objMap = <int, String>{};
    final streamMap = <int, List<int>>{};

    final objRegex = RegExp(r'(\d+)\s+\d+\s+obj\b([\s\S]*?)endobj');
    for (final m in objRegex.allMatches(latin)) {
      final objId = int.tryParse(m.group(1) ?? '');
      if (objId == null) continue;
      final body = m.group(2) ?? '';
      objMap[objId] = body;

      final sIdx = body.indexOf('stream');
      final eIdx = body.lastIndexOf('endstream');
      if (sIdx != -1 && eIdx > sIdx) {
        var rawStart = m.start + (m.group(0)!.indexOf('stream')) + 6;
        if (rawStart < bytes.length && bytes[rawStart] == 13) rawStart++;
        if (rawStart < bytes.length && bytes[rawStart] == 10) rawStart++;
        var rawEnd = m.start + m.group(0)!.lastIndexOf('endstream');
        if (rawEnd > rawStart && bytes[rawEnd - 1] == 10) rawEnd--;
        if (rawEnd > rawStart && bytes[rawEnd - 1] == 13) rawEnd--;
        if (rawEnd > rawStart && rawEnd <= bytes.length) {
          var payload = bytes.sublist(rawStart, rawEnd);
          if (body.contains('/FlateDecode')) {
            try {
              payload = zlib.decode(payload);
            } catch (_) {
              try {
                payload = ZLibCodec(raw: true).decode(payload);
              } catch (_) {}
            }
          }
          streamMap[objId] = payload;
        }
      }
    }

    // Collect /Type /Page objects (not /Pages) in object order.
    final pageIds = <int>[];
    for (final entry in objMap.entries) {
      if (RegExp(r'/Type\s*/Page\b').hasMatch(entry.value) &&
          !RegExp(r'/Type\s*/Pages\b').hasMatch(entry.value)) {
        pageIds.add(entry.key);
      }
    }
    pageIds.sort();

    final pages = <({int page, String text})>[];
    var totalExtractedChars = 0;
    var hasImages = latin.contains('/Subtype /Image') || latin.contains('/Subtype/Image');

    if (pageIds.isEmpty) {
      // Fallback: extract across all decompressed streams as Page 1.
      final buf = StringBuffer();
      for (final sBytes in streamMap.values) {
        final sText = _extractTextOperators(latin1.decode(sBytes));
        if (sText.isNotEmpty) buf.writeln(sText);
      }
      final t = buf.toString().trim();
      totalExtractedChars = t.length;
      if (t.isNotEmpty) pages.add((page: 1, text: t));
    } else {
      for (var i = 0; i < pageIds.length; i++) {
        final pageBody = objMap[pageIds[i]] ?? '';
        final contentRefs = <int>[];
        final arrMatch =
            RegExp(r'/Contents\s*\[([\s\S]*?)\]').firstMatch(pageBody);
        if (arrMatch != null) {
          for (final r
              in RegExp(r'(\d+)\s+\d+\s+R').allMatches(arrMatch.group(1)!)) {
            final id = int.tryParse(r.group(1) ?? '');
            if (id != null) contentRefs.add(id);
          }
        } else {
          final singleMatch =
              RegExp(r'/Contents\s+(\d+)\s+\d+\s+R').firstMatch(pageBody);
          final id = int.tryParse(singleMatch?.group(1) ?? '');
          if (id != null) contentRefs.add(id);
        }

        final pageBuf = StringBuffer();
        for (final refId in contentRefs) {
          final sBytes = streamMap[refId];
          if (sBytes == null) continue;
          final extracted = _extractTextOperators(latin1.decode(sBytes));
          if (extracted.isNotEmpty) {
            if (pageBuf.isNotEmpty) pageBuf.write(' ');
            pageBuf.write(extracted);
          }
        }
        final pageText = pageBuf.toString().trim();
        totalExtractedChars += pageText.length;
        pages.add((page: i + 1, text: pageText));
      }
    }

    final isScanned = totalExtractedChars < 20 && hasImages;
    return (pages: pages, isScannedLikely: isScanned);
  }

  static String _extractTextOperators(String streamContent) {
    final out = StringBuffer();
    final btEt = RegExp(r'\bBT\b([\s\S]*?)\bET\b');
    for (final block in btEt.allMatches(streamContent)) {
      final inner = block.group(1) ?? '';
      // Extract literal strings inside (...) before Tj / TJ / ' / "
      var i = 0;
      while (i < inner.length) {
        if (inner[i] == '(') {
          final parsed = _readPdfLiteralString(inner, i);
          if (parsed.text.isNotEmpty) {
            out.write(parsed.text);
          }
          i = parsed.nextIndex;
        } else if (inner.startsWith('Td', i) ||
            inner.startsWith('TD', i) ||
            inner.startsWith('T*', i)) {
          if (out.isNotEmpty && !out.toString().endsWith('\n')) {
            out.write(' ');
          }
          i += 2;
        } else {
          i++;
        }
      }
      if (out.isNotEmpty) out.write('\n');
    }
    return out.toString().replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  }

  static ({String text, int nextIndex}) _readPdfLiteralString(
      String src, int start) {
    final buf = StringBuffer();
    var depth = 0;
    var i = start;
    while (i < src.length) {
      final ch = src[i];
      if (ch == '\\' && i + 1 < src.length) {
        final next = src[i + 1];
        switch (next) {
          case 'n':
            buf.write('\n');
          case 'r':
            buf.write('\r');
          case 't':
            buf.write('\t');
          case '(':
          case ')':
          case '\\':
            buf.write(next);
          default:
            buf.write(next);
        }
        i += 2;
        continue;
      }
      if (ch == '(') {
        if (depth > 0) buf.write('(');
        depth++;
      } else if (ch == ')') {
        depth--;
        if (depth == 0) return (text: buf.toString(), nextIndex: i + 1);
        buf.write(')');
      } else {
        buf.write(ch);
      }
      i++;
    }
    return (text: buf.toString(), nextIndex: i);
  }

  static List<String> _chunkText(
    String text, {
    int chunkSize = 700,
    int overlap = 120,
  }) {
    final clean = text.trim();
    if (clean.isEmpty) return const [];
    if (clean.length <= chunkSize) return [clean];
    final out = <String>[];
    var start = 0;
    while (start < clean.length) {
      final end = math.min(clean.length, start + chunkSize);
      out.add(clean.substring(start, end).trim());
      if (end >= clean.length) break;
      start = math.max(start + 1, end - overlap);
    }
    return out;
  }

  /// BM25 keyword retrieval across all selected [documents].
  static List<RagRetrievedHit> retrieveTopChunks({
    required List<IndexedRagDocument> documents,
    required String query,
    int topK = 5,
  }) {
    final allChunks = <RagChunk>[
      for (final d in documents) ...d.chunks,
    ];
    if (allChunks.isEmpty) return const [];

    final queryTerms = _tokenize(query);
    if (queryTerms.isEmpty) {
      return allChunks
          .take(topK)
          .map((c) => RagRetrievedHit(chunk: c, score: 1.0))
          .toList(growable: false);
    }

    final docTokens = allChunks.map((c) => _tokenize(c.text)).toList();
    final avgLen =
        docTokens.fold<int>(0, (s, t) => s + t.length) / docTokens.length;
    const k1 = 1.5;
    const b = 0.75;

    final df = <String, int>{};
    for (final term in queryTerms.toSet()) {
      df[term] = docTokens.where((dt) => dt.contains(term)).length;
    }

    final hits = <RagRetrievedHit>[];
    for (var i = 0; i < allChunks.length; i++) {
      final tokens = docTokens[i];
      if (tokens.isEmpty) continue;
      var score = 0.0;
      for (final term in queryTerms) {
        final tf = tokens.where((t) => t == term).length;
        if (tf == 0) continue;
        final n = df[term] ?? 0;
        final idf = math.log((allChunks.length - n + 0.5) / (n + 0.5) + 1.0);
        final denom = tf + k1 * (1 - b + b * (tokens.length / avgLen));
        score += idf * ((tf * (k1 + 1)) / denom);
      }
      if (score > 0) {
        hits.add(RagRetrievedHit(chunk: allChunks[i], score: score));
      }
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    if (hits.isEmpty) {
      return allChunks
          .take(topK)
          .map((c) => RagRetrievedHit(chunk: c, score: 0.1))
          .toList(growable: false);
    }
    return hits.take(topK).toList(growable: false);
  }

  static String buildGroundedPrompt({
    required String userQuestion,
    required List<RagRetrievedHit> hits,
    bool documentOnlyMode = true,
  }) {
    final b = StringBuffer();
    if (documentOnlyMode) {
      b.writeln(
        'Answer using ONLY the document excerpts below. Cite page numbers like [filename, p. N]. If the answer is not in the excerpts, state that clearly.',
      );
    } else {
      b.writeln(
        'Use the document excerpts below when relevant and cite page numbers like [filename, p. N].',
      );
    }
    b.writeln();
    for (final h in hits) {
      b.writeln(
        '[${h.chunk.docName}, p. ${h.chunk.pageNumber}]: ${h.chunk.text}',
      );
      b.writeln();
    }
    b.writeln('Question: $userQuestion');
    return b.toString();
  }

  static List<String> _tokenize(String s) => s
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((t) => t.length >= 2)
      .toList(growable: false);
}
