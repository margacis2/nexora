import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../platform/android/pdf_platform_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Page entry tracking selection, reordering, and rotation before PDF export.
class PdfPageSpec {
  const PdfPageSpec({
    required this.sourceIndex,
    this.rotationDegrees = 0,
    this.selected = true,
  });

  final int sourceIndex;
  final int rotationDegrees;
  final bool selected;

  PdfPageSpec copyWith({int? rotationDegrees, bool? selected}) {
    return PdfPageSpec(
      sourceIndex: sourceIndex,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      selected: selected ?? this.selected,
    );
  }
}

/// PDF utility powered by Android's built-in `PdfRenderer` + `PdfDocument`
/// (zero PDFium `.so` bundle overhead).
class PdfToolsScreen extends StatefulWidget {
  const PdfToolsScreen({super.key, this.initialFilePath});

  final String? initialFilePath;

  @override
  State<PdfToolsScreen> createState() => _PdfToolsScreenState();
}

class _PdfToolsScreenState extends State<PdfToolsScreen> {
  final PdfPlatformBridge _pdf = const PdfPlatformBridge();
  final TextEditingController _searchCtrl = TextEditingController();

  String? _filePath;
  int _pageCount = 0;
  int _currentSlot = 0;
  List<PdfPageSpec> _pages = const [];
  Uint8List? _renderedPage;
  bool _busy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    if (widget.initialFilePath != null) {
      _openPdfPath(widget.initialFilePath!);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndOpenPdf() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Open PDF document',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked == null) return;
    final path = await _ensureLocalPath(picked);
    await _openPdfPath(path);
  }

  Future<String> _ensureLocalPath(PlatformFile picked) async {
    if (picked.path != null) return picked.path!;
    final dir = await getTemporaryDirectory();
    final target = File(p.join(dir.path, picked.name));
    await target.writeAsBytes(await picked.readAsBytes());
    return target.path;
  }

  Future<void> _openPdfPath(String path) async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      final count = await _pdf.getPageCount(path);
      final specs = List<PdfPageSpec>.generate(
        count,
        (i) => PdfPageSpec(sourceIndex: i),
      );
      setState(() {
        _filePath = path;
        _pageCount = count;
        _pages = specs;
        _currentSlot = 0;
      });
      if (count > 0) {
        await _renderCurrent();
      } else {
        setState(() => _renderedPage = null);
      }
    } catch (e) {
      setState(() => _statusMessage = 'Could not open PDF: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _renderCurrent() async {
    final path = _filePath;
    if (path == null || _pages.isEmpty) return;
    final spec = _pages[_currentSlot];
    setState(() => _busy = true);
    try {
      final bytes = await _pdf.renderPage(
        path: path,
        pageIndex: spec.sourceIndex,
        rotation: spec.rotationDegrees,
      );
      if (mounted) setState(() => _renderedPage = bytes);
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Render error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _searchInPdf() async {
    final path = _filePath;
    final q = _searchCtrl.text.trim();
    if (path == null || q.isEmpty) return;
    final res = await _pdf.searchText(path: path, query: q);
    if (!mounted) return;
    if (res.pages.isEmpty) {
      setState(() {
        _statusMessage = res.exactPageMatch
            ? 'No matches for "$q".'
            : 'No uncompressed text match found (Android 15+ needed for full compressed text indexing).';
      });
    } else {
      final firstSource = res.pages.first;
      final slot = _pages.indexWhere((s) => s.sourceIndex == firstSource);
      if (slot >= 0) {
        setState(() {
          _currentSlot = slot;
          _statusMessage =
              'Found "$q" on page(s): ${res.pages.map((i) => i + 1).join(', ')}';
        });
        await _renderCurrent();
      }
    }
  }

  Future<void> _exportSelection({required bool selectedOnly}) async {
    final path = _filePath;
    if (path == null || _pages.isEmpty) return;
    final chosen = selectedOnly
        ? _pages.where((p) => p.selected).toList()
        : _pages;
    if (chosen.isEmpty) {
      setState(() => _statusMessage = 'Select at least one page to extract.');
      return;
    }
    final nameCtrl = TextEditingController(
      text: '${p.basenameWithoutExtension(path)}_edited.pdf',
    );
    final outName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(selectedOnly ? 'Extract & Export PDF' : 'Save Reordered PDF'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Output filename'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('Export'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (outName == null || outName.isEmpty) return;

    setState(() => _busy = true);
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final pdfDir = Directory(p.join(docsDir.path, 'exports', 'pdf'));
      await pdfDir.create(recursive: true);
      final safeName = outName.endsWith('.pdf') ? outName : '$outName.pdf';
      final outPath = p.join(pdfDir.path, safeName);

      await _pdf.exportTransformedPdf(
        sourcePath: path,
        pageIndices: chosen.map((e) => e.sourceIndex).toList(),
        rotations: chosen.map((e) => e.rotationDegrees).toList(),
        outputPath: outPath,
      );
      if (mounted) {
        setState(() => _statusMessage = 'Exported to $outPath');
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mergeWithAnotherPdf() async {
    final first = _filePath;
    if (first == null) return;
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Select PDF(s) to append',
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (picked.isEmpty) return;

    setState(() => _busy = true);
    try {
      final paths = <String>[first];
      for (final file in picked) {
        paths.add(await _ensureLocalPath(file));
      }
      final docsDir = await getApplicationDocumentsDirectory();
      final outPath = p.join(
        docsDir.path,
        'exports',
        'pdf',
        'merged_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await _pdf.mergePdfs(sourcePaths: paths, outputPath: outPath);
      if (mounted) {
        setState(() => _statusMessage = 'Merged ${paths.length} PDFs -> $outPath');
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Merge failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _splitCurrentPdf() async {
    final path = _filePath;
    if (path == null) return;
    setState(() => _busy = true);
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final outDir = p.join(docsDir.path, 'exports', 'pdf', 'split');
      final created = await _pdf.splitPdf(
        sourcePath: path,
        outputDir: outDir,
        baseName: p.basenameWithoutExtension(path),
      );
      if (mounted) {
        setState(
          () => _statusMessage = 'Split into ${created.length} pages in $outDir',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _statusMessage = 'Split failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _pages.isNotEmpty ? _pages[_currentSlot] : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(_filePath == null ? 'PDF Tools' : p.basename(_filePath!)),
        actions: [
          IconButton(
            tooltip: 'Open PDF',
            onPressed: _pickAndOpenPdf,
            icon: const Icon(Icons.folder_open_outlined),
          ),
          if (_filePath != null)
            IconButton(
              tooltip: 'Share PDF',
              onPressed: () => SharePlus.instance.share(
                ShareParams(files: [XFile(_filePath!)]),
              ),
              icon: const Icon(Icons.share_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsivePageContainer(
          child: _filePath == null
              ? Center(
                  child: NexoraEmptyState(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'Open a PDF Document',
                    message:
                        'Uses Android native PdfRenderer & PdfDocument (zero native library bloat). '
                        'View, zoom, rotate, reorder, extract, merge, and split pages cleanly.',
                    actionLabel: 'Pick PDF File',
                    onAction: _pickAndOpenPdf,
                  ),
                )
              : Column(
                  children: [
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Search text (when exposed)...',
                              isDense: true,
                              prefixIcon: Icon(Icons.search_rounded),
                            ),
                            onSubmitted: (_) => _searchInPdf(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: _searchInPdf,
                          child: const Text('Find'),
                        ),
                      ],
                    ),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _statusMessage!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Expanded(
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            if (_renderedPage != null)
                              InteractiveViewer(
                                minScale: 0.8,
                                maxScale: 4.5,
                                child: Center(
                                  child: Image.memory(
                                    _renderedPage!,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              )
                            else if (!_pdf.isAndroid)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'Native Android PdfRenderer preview activates on Android devices.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            else
                              const Center(child: Text('No rendered preview')),
                            if (_busy)
                              const Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: LinearProgressIndicator(minHeight: 2),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (current != null)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Previous page',
                            onPressed: _currentSlot > 0
                                ? () {
                                    setState(() => _currentSlot--);
                                    _renderCurrent();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Text(
                            'Page ${_currentSlot + 1}/$_pageCount (src #${current.sourceIndex + 1})',
                          ),
                          IconButton(
                            tooltip: 'Next page',
                            onPressed: _currentSlot < _pages.length - 1
                                ? () {
                                    setState(() => _currentSlot++);
                                    _renderCurrent();
                                  }
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                          IconButton(
                            tooltip: 'Rotate 90°',
                            onPressed: () {
                              setState(() {
                                final updated = [..._pages];
                                updated[_currentSlot] = current.copyWith(
                                  rotationDegrees:
                                      (current.rotationDegrees + 90) % 360,
                                );
                                _pages = updated;
                              });
                              _renderCurrent();
                            },
                            icon: const Icon(Icons.rotate_right_rounded),
                          ),
                          FilterChip(
                            label: const Text('Include'),
                            selected: current.selected,
                            onSelected: (v) {
                              setState(() {
                                final updated = [..._pages];
                                updated[_currentSlot] =
                                    current.copyWith(selected: v);
                                _pages = updated;
                              });
                            },
                          ),
                          IconButton(
                            tooltip: 'Move page earlier',
                            onPressed: _currentSlot > 0
                                ? () {
                                    setState(() {
                                      final updated = [..._pages];
                                      final item =
                                          updated.removeAt(_currentSlot);
                                      updated.insert(_currentSlot - 1, item);
                                      _pages = updated;
                                      _currentSlot--;
                                    });
                                  }
                                : null,
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.tonal(
                          onPressed: () =>
                              _exportSelection(selectedOnly: true),
                          child: const Text('Extract Selected'),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              _exportSelection(selectedOnly: false),
                          child: const Text('Save Order/Rotations'),
                        ),
                        OutlinedButton(
                          onPressed: _mergeWithAnotherPdf,
                          child: const Text('Merge PDF'),
                        ),
                        OutlinedButton(
                          onPressed: _splitCurrentPdf,
                          child: const Text('Split Pages'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
        ),
      ),
    );
  }
}
