import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme/nexora_theme.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'image_editor_processor.dart';

/// Isolate-backed image editor with downsampled preview, Undo/Redo stack,
/// crop/rotate/flip/resize, color adjustments, filters, and non-destructive export.
class ImageEditorScreen extends StatefulWidget {
  const ImageEditorScreen({super.key});

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  String? _originalName;
  Uint8List? _originalBytes;
  Uint8List? _downsampledBase;
  Uint8List? _previewBytes;

  final List<ImageEditParams> _undoStack = [];
  final List<ImageEditParams> _redoStack = [];
  ImageEditParams _current = const ImageEditParams();

  ImageExportFormat _format = ImageExportFormat.jpeg;
  int _quality = 88;
  bool _processing = false;
  String? _savedPath;

  Future<void> _pickImage() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select image to edit',
      type: FileType.image,
    );
    if (picked == null) return;

    setState(() {
      _processing = true;
      _savedPath = null;
    });

    try {
      final raw = await picked.readAsBytes();
      final previewBase = await compute(
        ImageEditorProcessor.buildDownsampledPreview,
        raw,
      );
      if (!mounted) return;
      setState(() {
        _originalName = picked.name;
        _originalBytes = raw;
        _downsampledBase = previewBase;
        _previewBytes = previewBase;
        _current = const ImageEditParams();
        _undoStack.clear();
        _redoStack.clear();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _applyUpdate(ImageEditParams next) async {
    final base = _downsampledBase;
    if (base == null) return;
    _undoStack.add(_current);
    _redoStack.clear();
    await _renderPreview(next, base);
  }

  Future<void> _renderPreview(ImageEditParams params, Uint8List base) async {
    setState(() {
      _current = params;
      _processing = true;
    });
    try {
      final rendered = await compute(
        (msg) => ImageEditorProcessor.applyEdits(
          sourceBytes: msg.$1,
          params: msg.$2,
          format: ImageExportFormat.png,
        ),
        (base, params),
      );
      if (mounted) setState(() => _previewBytes = rendered);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _undo() async {
    if (_undoStack.isEmpty || _downsampledBase == null) return;
    _redoStack.add(_current);
    final prev = _undoStack.removeLast();
    await _renderPreview(prev, _downsampledBase!);
  }

  Future<void> _redo() async {
    if (_redoStack.isEmpty || _downsampledBase == null) return;
    _undoStack.add(_current);
    final next = _redoStack.removeLast();
    await _renderPreview(next, _downsampledBase!);
  }

  Future<void> _exportNewImage() async {
    final raw = _originalBytes;
    if (raw == null) return;
    setState(() => _processing = true);
    try {
      final outBytes = await compute(
        (msg) => ImageEditorProcessor.applyEdits(
          sourceBytes: msg.$1,
          params: msg.$2,
          format: msg.$3,
          jpegQuality: msg.$4,
        ),
        (raw, _current, _format, _quality),
      );

      final docsDir = await getApplicationDocumentsDirectory();
      final outDir = Directory(p.join(docsDir.path, 'exports', 'images'));
      await outDir.create(recursive: true);
      final base = p.basenameWithoutExtension(_originalName ?? 'image');
      final fileName =
          '${base}_nexora_${DateTime.now().millisecondsSinceEpoch}.${_format.ext}';
      final outFile = File(p.join(outDir.path, fileName));
      await outFile.writeAsBytes(outBytes, flush: true);

      if (mounted) {
        setState(() => _savedPath = outFile.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved new image (${(outBytes.length / 1024).toStringAsFixed(1)} KB); original preserved.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Basic Image Editor'),
        actions: [
          IconButton(
            tooltip: 'Open image',
            onPressed: _pickImage,
            icon: const Icon(Icons.photo_library_outlined),
          ),
          IconButton(
            tooltip: 'Undo',
            onPressed: _undoStack.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            tooltip: 'Redo',
            onPressed: _redoStack.isEmpty ? null : _redo,
            icon: const Icon(Icons.redo_rounded),
          ),
          if (_savedPath != null)
            IconButton(
              tooltip: 'Share exported image',
              onPressed: () => SharePlus.instance.share(
                ShareParams(files: [XFile(_savedPath!)]),
              ),
              icon: const Icon(Icons.share_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsivePageContainer(
          child: _previewBytes == null
              ? Center(
                  child: NexoraEmptyState(
                    icon: Icons.tune_rounded,
                    title: 'Select an Image to Edit',
                    message:
                        'Uses downsampled previews so large photos stay smooth without exhausting memory, and always saves as a new file.',
                    actionLabel: 'Pick Image',
                    onAction: _pickImage,
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.symmetric(
                    vertical: NexoraTokens.spaceSm,
                  ),
                  children: [
                    SizedBox(
                      height: 260,
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Center(
                              child: Image.memory(
                                _previewBytes!,
                                fit: BoxFit.contain,
                              ),
                            ),
                            if (_processing)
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
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.rotate_right_rounded),
                          label: const Text('Rotate 90°'),
                          onPressed: () => _applyUpdate(
                            _current.copyWith(
                              rotateTurns: (_current.rotateTurns + 1) % 4,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.flip_rounded),
                          label: const Text('Flip H'),
                          onPressed: () => _applyUpdate(
                            _current.copyWith(
                              flipHorizontal: !_current.flipHorizontal,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.swap_vert_rounded),
                          label: const Text('Flip V'),
                          onPressed: () => _applyUpdate(
                            _current.copyWith(
                              flipVertical: !_current.flipVertical,
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.crop_rounded),
                          label: Text('Crop ${_current.cropMarginPercent}%'),
                          onPressed: () => _applyUpdate(
                            _current.copyWith(
                              cropMarginPercent:
                                  (_current.cropMarginPercent + 5) % 25,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final preset in ImageFilterPreset.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(preset.label),
                                selected: _current.filter == preset,
                                onSelected: (_) => _applyUpdate(
                                  _current.copyWith(filter: preset),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SliderRow(
                      label: 'Brightness',
                      value: _current.brightness,
                      min: 0.4,
                      max: 1.6,
                      onChanged: (v) =>
                          _applyUpdate(_current.copyWith(brightness: v)),
                    ),
                    _SliderRow(
                      label: 'Contrast',
                      value: _current.contrast,
                      min: 0.4,
                      max: 1.6,
                      onChanged: (v) =>
                          _applyUpdate(_current.copyWith(contrast: v)),
                    ),
                    _SliderRow(
                      label: 'Saturation',
                      value: _current.saturation,
                      min: 0.0,
                      max: 2.0,
                      onChanged: (v) =>
                          _applyUpdate(_current.copyWith(saturation: v)),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int?>(
                                    initialValue: _current.resizeMaxDim,
                                    decoration: const InputDecoration(
                                      labelText: 'Resize Max Dimension',
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: null,
                                        child: Text('Original'),
                                      ),
                                      DropdownMenuItem(
                                        value: 1920,
                                        child: Text('1920 px'),
                                      ),
                                      DropdownMenuItem(
                                        value: 1280,
                                        child: Text('1280 px'),
                                      ),
                                      DropdownMenuItem(
                                        value: 800,
                                        child: Text('800 px'),
                                      ),
                                    ],
                                    onChanged: (v) => _applyUpdate(
                                      _current.copyWith(
                                        resizeMaxDim: v,
                                        clearResize: v == null,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child:
                                      DropdownButtonFormField<ImageExportFormat>(
                                    initialValue: _format,
                                    decoration: const InputDecoration(
                                      labelText: 'Format',
                                    ),
                                    items: [
                                      for (final f in ImageExportFormat.values)
                                        DropdownMenuItem(
                                          value: f,
                                          child: Text(f.label),
                                        ),
                                    ],
                                    onChanged: (f) {
                                      if (f != null) setState(() => _format = f);
                                    },
                                  ),
                                ),
                              ],
                            ),
                            if (_format == ImageExportFormat.jpeg) ...[
                              const SizedBox(height: 8),
                              Text('JPEG Compression Quality: $_quality%'),
                              Slider(
                                value: _quality.toDouble(),
                                min: 20,
                                max: 100,
                                divisions: 16,
                                onChanged: (v) =>
                                    setState(() => _quality = v.round()),
                              ),
                            ],
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                icon: const Icon(Icons.save_alt_rounded),
                                label: const Text('Save as New Image'),
                                onPressed:
                                    _processing ? null : _exportNewImage,
                              ),
                            ),
                            if (_savedPath != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Exported: $_savedPath',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            value.toStringAsFixed(2),
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
