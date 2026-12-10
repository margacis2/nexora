import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

enum DocumentKind {
  pdf('PDF'),
  markdown('Markdown'),
  csv('CSV Table'),
  text('Plain Text'),
  docxPreview('DOCX Preview (Read-Only)'),
  xlsxPreview('XLSX Preview (Read-Only)'),
  pptxPreview('PPTX Preview (Read-Only)'),
  legacyOffice('Legacy Office Format');

  const DocumentKind(this.label);
  final String label;
}

class ParsedDocument {
  const ParsedDocument({
    required this.kind,
    required this.fileName,
    required this.filePath,
    this.textContent = '',
    this.csvRows = const [],
    this.isReadOnlyPreview = true,
    this.notice,
  });

  final DocumentKind kind;
  final String fileName;
  final String filePath;
  final String textContent;
  final List<List<String>> csvRows;
  final bool isReadOnlyPreview;
  final String? notice;
}

/// Lightweight local document parser for TXT, Markdown, CSV, and read-only
/// OpenXML previews (`.docx`, `.xlsx`, `.pptx`) without bundling LibreOffice.
class DocumentParser {
  const DocumentParser._();

  static Future<ParsedDocument> parseFile({
    required String fileName,
    required String filePath,
    required List<int> bytes,
  }) async {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) {
      return ParsedDocument(
        kind: DocumentKind.pdf,
        fileName: fileName,
        filePath: filePath,
      );
    }
    if (lower.endsWith('.md') || lower.endsWith('.markdown')) {
      return ParsedDocument(
        kind: DocumentKind.markdown,
        fileName: fileName,
        filePath: filePath,
        textContent: utf8.decode(bytes, allowMalformed: true),
      );
    }
    if (lower.endsWith('.csv')) {
      final raw = utf8.decode(bytes, allowMalformed: true);
      return ParsedDocument(
        kind: DocumentKind.csv,
        fileName: fileName,
        filePath: filePath,
        textContent: raw,
        csvRows: parseCsv(raw),
      );
    }
    if (lower.endsWith('.txt') || lower.endsWith('.log') || lower.endsWith('.json')) {
      return ParsedDocument(
        kind: DocumentKind.text,
        fileName: fileName,
        filePath: filePath,
        textContent: utf8.decode(bytes, allowMalformed: true),
      );
    }
    if (lower.endsWith('.docx')) {
      return ParsedDocument(
        kind: DocumentKind.docxPreview,
        fileName: fileName,
        filePath: filePath,
        textContent: extractDocxText(bytes),
        notice:
            'Read-only preview extracted from word/document.xml. Formatting/tracked changes require an external office app.',
      );
    }
    if (lower.endsWith('.xlsx')) {
      final rows = extractXlsxRows(bytes);
      return ParsedDocument(
        kind: DocumentKind.xlsxPreview,
        fileName: fileName,
        filePath: filePath,
        csvRows: rows,
        notice:
            'Read-only preview extracted from worksheet XML. Formula evaluation & editing require an external office app.',
      );
    }
    if (lower.endsWith('.pptx')) {
      return ParsedDocument(
        kind: DocumentKind.pptxPreview,
        fileName: fileName,
        filePath: filePath,
        textContent: extractPptxText(bytes),
        notice:
            'Read-only slide text preview extracted from ppt/slides/slide*.xml.',
      );
    }
    return ParsedDocument(
      kind: DocumentKind.legacyOffice,
      fileName: fileName,
      filePath: filePath,
      notice:
          'Binary legacy Office files (.doc/.xls/.ppt) are not rendered natively to keep APK size minimal. Open in Collabora Office, ONLYOFFICE, or an installed office viewer.',
    );
  }

  /// Parses RFC-4180 CSV text cleanly into rows of cells.
  static List<List<String>> parseCsv(String raw) {
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final cell = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < raw.length && raw[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cell.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(cell.toString());
          cell.clear();
        } else if (ch == '\r') {
          continue;
        } else if (ch == '\n') {
          currentRow.add(cell.toString());
          cell.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else {
          cell.write(ch);
        }
      }
    }
    if (cell.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(cell.toString());
      rows.add(currentRow);
    }
    return rows;
  }

  static String extractDocxText(List<int> zipBytes) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    final docEntry = archive.files
        .where((f) => f.isFile && f.name == 'word/document.xml')
        .firstOrNull;
    if (docEntry == null) {
      throw const FormatException('Missing word/document.xml in DOCX');
    }
    final xml = utf8.decode(docEntry.content as List<int>, allowMalformed: true);
    final buffer = StringBuffer();
    for (final paraXml in _matchTagBlocks(xml, 'w:p')) {
      final line = _joinTagTexts(paraXml, 'w:t');
      if (line.trim().isNotEmpty) {
        buffer.writeln(line);
        buffer.writeln();
      }
    }
    return buffer.toString().trim();
  }

  static List<List<String>> extractXlsxRows(List<int> zipBytes) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    final shared = <String>[];
    final sharedEntry = archive.files
        .where((f) => f.isFile && f.name == 'xl/sharedStrings.xml')
        .firstOrNull;
    if (sharedEntry != null) {
      final ssXml =
          utf8.decode(sharedEntry.content as List<int>, allowMalformed: true);
      for (final siXml in _matchTagBlocks(ssXml, 'si')) {
        shared.add(_joinTagTexts(siXml, 't'));
      }
    }

    final sheetEntry = archive.files
        .where(
          (f) =>
              f.isFile &&
              f.name.startsWith('xl/worksheets/sheet') &&
              f.name.endsWith('.xml'),
        )
        .firstOrNull;
    if (sheetEntry == null) {
      throw const FormatException('No worksheet XML found in XLSX');
    }
    final sheetXml =
        utf8.decode(sheetEntry.content as List<int>, allowMalformed: true);
    final rows = <List<String>>[];
    for (final rowXml in _matchTagBlocks(sheetXml, 'row')) {
      final rowValues = <String>[];
      final cellMatches = RegExp(
        r'<c\b([^>]*?)(?:/>|>([\s\S]*?)</c>)',
      ).allMatches(rowXml);
      for (final m in cellMatches) {
        final attrs = m.group(1) ?? '';
        final body = m.group(2) ?? '';
        final type = RegExp(r'\bt\s*=\s*"([^"]*)"').firstMatch(attrs)?.group(1);
        final valText = _joinTagTexts(body, 'v');
        if (type == 's') {
          final idx = int.tryParse(valText);
          rowValues.add(
            (idx != null && idx >= 0 && idx < shared.length) ? shared[idx] : '',
          );
        } else if (type == 'inlineStr') {
          rowValues.add(_joinTagTexts(body, 't'));
        } else {
          rowValues.add(valText);
        }
      }
      if (rowValues.isNotEmpty) rows.add(rowValues);
    }
    return rows;
  }

  static String extractPptxText(List<int> zipBytes) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    final slideFiles = archive.files
        .where(
          (f) =>
              f.isFile &&
              f.name.startsWith('ppt/slides/slide') &&
              f.name.endsWith('.xml'),
        )
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    if (slideFiles.isEmpty) {
      throw const FormatException('No slide XML files found in PPTX');
    }

    final buf = StringBuffer();
    for (var i = 0; i < slideFiles.length; i++) {
      final xml = utf8.decode(
        slideFiles[i].content as List<int>,
        allowMalformed: true,
      );
      buf.writeln('--- Slide ${i + 1} ---');
      for (final pXml in _matchTagBlocks(xml, 'a:p')) {
        final line = _joinTagTexts(pXml, 'a:t');
        if (line.trim().isNotEmpty) {
          buf.writeln(line);
        }
      }
      buf.writeln();
    }
    return buf.toString().trim();
  }

  static Iterable<String> _matchTagBlocks(String xml, String tag) sync* {
    final esc = RegExp.escape(tag);
    final rx = RegExp('<$esc(?:\\s[^>]*)?>([\\s\\S]*?)</$esc>');
    for (final m in rx.allMatches(xml)) {
      yield m.group(1) ?? '';
    }
  }

  static String _joinTagTexts(String xml, String tag) {
    final esc = RegExp.escape(tag);
    final rx = RegExp('<$esc(?:\\s[^>]*)?>([\\s\\S]*?)</$esc>');
    final buf = StringBuffer();
    for (final m in rx.allMatches(xml)) {
      buf.write(_unescapeXml(m.group(1) ?? ''));
    }
    return buf.toString();
  }

  static String _unescapeXml(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
      final cp = int.tryParse(m.group(1)!, radix: 16);
      return cp == null ? m.group(0)! : String.fromCharCode(cp);
    }).replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
      final cp = int.tryParse(m.group(1)!);
      return cp == null ? m.group(0)! : String.fromCharCode(cp);
    });
  }

  /// Helper used for testing or exporting read-only previews to plain text.
  static Future<ParsedDocument> loadFromPath(String filePath) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();
    return parseFile(
      fileName: file.uri.pathSegments.last,
      filePath: filePath,
      bytes: bytes,
    );
  }
}
