import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexora/features/documents/document_parser.dart';

List<int> _makeZip(Map<String, String> entries) {
  final arch = Archive();
  entries.forEach((path, content) {
    final bytes = utf8.encode(content);
    arch.addFile(ArchiveFile(path, bytes.length, bytes));
  });
  return ZipEncoder().encode(arch);
}

void main() {
  test('parses CSV with quoted commas and newlines cleanly', () {
    const csv = 'Name,Amount,Note\n"Coffee, Latte",4.50,"Morning ""pick-me-up"""\nRent,1200,Monthly';
    final rows = DocumentParser.parseCsv(csv);
    expect(rows.length, 3);
    expect(rows[1], ['Coffee, Latte', '4.50', 'Morning "pick-me-up"']);
    expect(rows[2], ['Rent', '1200', 'Monthly']);
  });

  test('extracts read-only text preview from DOCX archive', () async {
    final docx = _makeZip({
      'word/document.xml':
          '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
              '<w:body><w:p><w:r><w:t>Hello NEXORA</w:t></w:r></w:p>'
              '<w:p><w:r><w:t>Offline Preview</w:t></w:r></w:p></w:body></w:document>',
    });
    final parsed = await DocumentParser.parseFile(
      fileName: 'sample.docx',
      filePath: '/tmp/sample.docx',
      bytes: docx,
    );
    expect(parsed.kind, DocumentKind.docxPreview);
    expect(parsed.textContent, contains('Hello NEXORA'));
    expect(parsed.textContent, contains('Offline Preview'));
    expect(parsed.isReadOnlyPreview, isTrue);
  });

  test('extracts read-only rows from XLSX archive', () async {
    final xlsx = _makeZip({
      'xl/sharedStrings.xml':
          '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
              '<si><t>Item</t></si><si><t>Budget</t></si><si><t>Server</t></si>'
              '</sst>',
      'xl/worksheets/sheet1.xml':
          '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
              '<sheetData>'
              '<row><c t="s"><v>0</v></c><c t="s"><v>1</v></c></row>'
              '<row><c t="s"><v>2</v></c><c><v>250</v></c></row>'
              '</sheetData></worksheet>',
    });
    final parsed = await DocumentParser.parseFile(
      fileName: 'sheet.xlsx',
      filePath: '/tmp/sheet.xlsx',
      bytes: xlsx,
    );
    expect(parsed.kind, DocumentKind.xlsxPreview);
    expect(parsed.csvRows, [
      ['Item', 'Budget'],
      ['Server', '250'],
    ]);
  });

  test('extracts read-only slide text from PPTX archive', () async {
    final pptx = _makeZip({
      'ppt/slides/slide1.xml':
          '<p:sld xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" '
              'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
              '<p:cSld><p:spTree><p:sp><p:txBody><a:p><a:r><a:t>NEXORA Pitch</a:t></a:r></a:p></p:txBody></p:sp></p:spTree></p:cSld></p:sld>',
    });
    final parsed = await DocumentParser.parseFile(
      fileName: 'deck.pptx',
      filePath: '/tmp/deck.pptx',
      bytes: pptx,
    );
    expect(parsed.kind, DocumentKind.pptxPreview);
    expect(parsed.textContent, contains('Slide 1'));
    expect(parsed.textContent, contains('NEXORA Pitch'));
  });
}
