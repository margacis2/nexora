import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'pdf_models.dart';

/// Secondary PDF Tools tab providing Merge, Split, Rotate/Reorder/Extract,
/// JPEG-backed Compress, Images -> PDF, clear progress + Cancel, and an
/// explicit notice on platform encryption limits.
class PdfToolsTab extends StatelessWidget {
  const PdfToolsTab({
    super.key,
    required this.filePath,
    required this.pageCount,
    required this.visiblePageIndex,
    required this.pages,
    required this.compressQuality,
    required this.busy,
    required this.progressText,
    required this.onCancelOperation,
    required this.onImagesToPdf,
    required this.onMergePdfs,
    required this.onSplitPdf,
    required this.onPickPdf,
    required this.onRotateCurrent,
    required this.onToggleIncludeCurrent,
    required this.onMoveCurrentEarlier,
    required this.onExtractSelected,
    required this.onSaveReordered,
    required this.onCompressQualityChanged,
    required this.onCompressPdf,
  });

  final String? filePath;
  final int pageCount;
  final int visiblePageIndex;
  final List<PdfPageSpec> pages;
  final int compressQuality;
  final bool busy;
  final String? progressText;
  final VoidCallback onCancelOperation;
  final VoidCallback onImagesToPdf;
  final VoidCallback onMergePdfs;
  final VoidCallback onSplitPdf;
  final VoidCallback onPickPdf;
  final VoidCallback onRotateCurrent;
  final ValueChanged<bool> onToggleIncludeCurrent;
  final VoidCallback? onMoveCurrentEarlier;
  final VoidCallback onExtractSelected;
  final VoidCallback onSaveReordered;
  final ValueChanged<int> onCompressQualityChanged;
  final VoidCallback onCompressPdf;

  @override
  Widget build(BuildContext context) {
    final current = pages.isNotEmpty
        ? pages[visiblePageIndex.clamp(0, pages.length - 1)]
        : null;

    return ResponsivePageContainer(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: NexoraShapes.spaceMd),
        children: [
          if (busy) ...[
            NexoraCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: LinearProgressIndicator()),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: onCancelOperation,
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Cancel'),
                      ),
                    ],
                  ),
                  if (progressText != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      progressText!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: NexoraShapes.spaceMd),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                icon: const Icon(Icons.image_outlined),
                label: const Text('Images → PDF'),
                onPressed: busy ? null : onImagesToPdf,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.merge_type_rounded),
                label: const Text('Merge PDFs'),
                onPressed: busy ? null : onMergePdfs,
              ),
              if (filePath != null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.call_split_rounded),
                  label: const Text('Split Pages'),
                  onPressed: busy ? null : onSplitPdf,
                ),
            ],
          ),
          const SizedBox(height: NexoraShapes.spaceMd),
          if (filePath == null)
            NexoraEmptyState(
              icon: Icons.build_outlined,
              title: 'No Active PDF Selected',
              message:
                  'Open a PDF from Library or use Images → PDF / Merge PDFs above.',
              actionLabel: 'Pick PDF',
              onAction: onPickPdf,
            )
          else ...[
            NexoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active Document: ${p.basename(filePath!)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (current != null)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Page ${visiblePageIndex + 1}/$pageCount'),
                        IconButton(
                          tooltip: 'Rotate 90°',
                          icon: const Icon(Icons.rotate_right_rounded),
                          onPressed: busy ? null : onRotateCurrent,
                        ),
                        FilterChip(
                          label: const Text('Include'),
                          selected: current.selected,
                          onSelected: busy ? null : onToggleIncludeCurrent,
                        ),
                        IconButton(
                          tooltip: 'Move page earlier',
                          icon: const Icon(Icons.arrow_upward_rounded),
                          onPressed: busy ? null : onMoveCurrentEarlier,
                        ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: busy ? null : onExtractSelected,
                        child: const Text('Extract Selected'),
                      ),
                      OutlinedButton(
                        onPressed: busy ? null : onSaveReordered,
                        child: const Text('Save Order & Rotations'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: NexoraShapes.spaceMd),
            NexoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Compress PDF (Quality: $compressQuality%)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Re-encodes pages using JPEG-backed streams via Android PdfDocument.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Slider(
                    value: compressQuality.toDouble(),
                    min: 35,
                    max: 90,
                    divisions: 11,
                    label: '$compressQuality%',
                    onChanged:
                        busy ? null : (v) => onCompressQualityChanged(v.round()),
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.compress_rounded),
                    label: const Text('Compress & Save PDF'),
                    onPressed: busy ? null : onCompressPdf,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: NexoraShapes.spaceMd),
          NexoraCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Password Protection & Text Editing: Android\'s built-in PdfRenderer/PdfDocument engine does not create password-encrypted PDFs or vector-edit existing text without bundling PDFium/iText (> 12 MB). Password-protected PDF viewing is supported on Android 15 (API 35+).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
