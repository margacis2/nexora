import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'document_parser.dart';

/// Documents Center combining native PDF viewer/tools, TXT/Markdown/CSV viewers,
/// read-only OpenXML previews, and explicit Collabora/ONLYOFFICE external handoff.
class DocumentsCenterScreen extends ConsumerStatefulWidget {
  const DocumentsCenterScreen({super.key});

  @override
  ConsumerState<DocumentsCenterScreen> createState() =>
      _DocumentsCenterScreenState();
}

class _DocumentsCenterScreenState extends ConsumerState<DocumentsCenterScreen> {
  ParsedDocument? _doc;
  bool _loading = false;
  bool _collaboraInstalled = false;
  bool _onlyOfficeInstalled = false;

  @override
  void initState() {
    super.initState();
    _detectExternalOfficeApps();
  }

  Future<void> _detectExternalOfficeApps() async {
    final bridge = ref.read(androidPlatformBridgeProvider);
    final collabora = await bridge.isPackageInstalled('com.collabora.libreoffice');
    final onlyOffice = await bridge.isPackageInstalled('com.onlyoffice.documents');
    if (mounted) {
      setState(() {
        _collaboraInstalled = collabora;
        _onlyOfficeInstalled = onlyOffice;
      });
    }
  }

  Future<void> _pickDocument() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Open Document',
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'txt',
        'md',
        'csv',
        'docx',
        'xlsx',
        'pptx',
        'doc',
        'xls',
        'ppt',
        'json',
      ],
    );
    if (picked == null) return;

    setState(() => _loading = true);
    try {
      final bytes = await picked.readAsBytes();
      var localPath = picked.path;
      if (localPath == null) {
        final tmp = await getTemporaryDirectory();
        final cached = File(p.join(tmp.path, picked.name));
        await cached.writeAsBytes(bytes, flush: true);
        localPath = cached.path;
      }

      if (picked.name.toLowerCase().endsWith('.pdf')) {
        if (mounted) {
          context.push('/tools/pdf?path=${Uri.encodeQueryComponent(localPath)}');
        }
        return;
      }

      final parsed = await DocumentParser.parseFile(
        fileName: picked.name,
        filePath: localPath,
        bytes: bytes,
      );
      if (mounted) setState(() => _doc = parsed);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed reading document: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
    final theme = Theme.of(context);

    return NexoraScaffold(
      moduleId: 'documents',
      title: doc?.fileName ?? 'Documents Center',
      subtitle: doc == null ? 'TXT, Markdown, CSV & Office preview' : doc.filePath,
      actions: [
        IconButton(
          tooltip: 'Open document',
          onPressed: _pickDocument,
          icon: const Icon(Icons.folder_open_outlined),
        ),
        if (doc != null)
          IconButton(
            tooltip: 'Open / Share externally',
            onPressed: () => SharePlus.instance.share(
              ShareParams(files: [XFile(doc.filePath)]),
            ),
            icon: const Icon(Icons.open_in_new_rounded),
          ),
      ],
      body: SafeArea(
        child: ResponsivePageContainer(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : doc == null
                  ? ListView(
                      padding: const EdgeInsets.symmetric(
                        vertical: NexoraTokens.spaceMd,
                      ),
                      children: [
                        NexoraEmptyState(
                          icon: Icons.description_outlined,
                          title: 'Open Local Documents',
                          message:
                              'Supports native PDF viewing/manipulation, TXT, Markdown, CSV tables, '
                              'and read-only DOCX/XLSX/PPTX previews without bundling LibreOffice.',
                          actionLabel: 'Pick Document',
                          onAction: _pickDocument,
                        ),
                        const SizedBox(height: NexoraTokens.spaceMd),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'External Office Integration Status',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Collabora Office: ${_collaboraInstalled ? "Installed" : "Not detected"}\n'
                                  'ONLYOFFICE Documents: ${_onlyOfficeInstalled ? "Installed" : "Not detected"}',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Full WYSIWYG DOCX/XLSX/PPTX editing uses installed external office apps '
                                  'or optional downloadable document mini-apps from the Store so the core APK stays lean.',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.storefront_outlined),
                                  label: const Text('Browse Mini-App Store'),
                                  onPressed: () => context.push('/store'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: doc.kind.label,
                              icon: Icons.visibility_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            if (doc.filePath.isNotEmpty)
                              OutlinedButton.icon(
                                icon: const Icon(Icons.edit_note_outlined),
                                label: const Text('Open in External Office App'),
                                onPressed: () => SharePlus.instance.share(
                                  ShareParams(files: [XFile(doc.filePath)]),
                                ),
                              ),
                          ],
                        ),
                        if (doc.notice != null) ...[
                          const SizedBox(height: 8),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                doc.notice!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Expanded(
                          child: _DocumentBodyView(doc: doc),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}

class _DocumentBodyView extends StatelessWidget {
  const _DocumentBodyView({required this.doc});

  final ParsedDocument doc;

  @override
  Widget build(BuildContext context) {
    if (doc.kind == DocumentKind.csv || doc.kind == DocumentKind.xlsxPreview) {
      if (doc.csvRows.isEmpty) {
        return const Center(child: Text('Spreadsheet / CSV appears empty.'));
      }
      final colCount = doc.csvRows
          .map((r) => r.length)
          .reduce((a, b) => a > b ? a : b);
      final headers = doc.csvRows.first;
      final bodyRows = doc.csvRows.skip(1).take(200).toList();
      return Card(
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: List<DataColumn>.generate(
                colCount,
                (i) => DataColumn(
                  label: Text(i < headers.length ? headers[i] : 'Col ${i + 1}'),
                ),
              ),
              rows: [
                for (final row in bodyRows)
                  DataRow(
                    cells: List<DataCell>.generate(
                      colCount,
                      (i) => DataCell(Text(i < row.length ? row[i] : '')),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (doc.textContent.isEmpty) {
      return const Center(child: Text('No extractable text preview.'));
    }

    return Card(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(NexoraTokens.spaceMd),
        child: SelectableText(
          doc.textContent,
          style: doc.kind == DocumentKind.text
              ? const TextStyle(fontFamily: 'monospace', height: 1.5)
              : const TextStyle(height: 1.55),
        ),
      ),
    );
  }
}
