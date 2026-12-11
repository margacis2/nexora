import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/design/nexora_colors.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'studio_project.dart';
import 'studio_storage_service.dart';

/// Built-in Mini-App Developer Studio with Beginner (no-code visual builder)
/// and Advanced (HTML/CSS/JS/manifest code editor + .nexora builder) modes.
class MiniAppStudioScreen extends ConsumerStatefulWidget {
  const MiniAppStudioScreen({super.key});

  @override
  ConsumerState<MiniAppStudioScreen> createState() =>
      _MiniAppStudioScreenState();
}

class _MiniAppStudioScreenState extends ConsumerState<MiniAppStudioScreen> {
  final StudioStorageService _storage = StudioStorageService();
  List<StudioProject> _projects = const [];
  StudioProject? _active;
  int _activePageIndex = 0;
  String _activeFile = 'index.html';
  bool _loading = true;
  bool _busy = false;
  final TextEditingController _codeCtrl = TextEditingController();
  final List<String> _consoleLogs = [];

  static const _accentPalette = [
    '#4F46E5',
    '#06B6D4',
    '#EC4899',
    '#10B981',
    '#F59E0B',
    '#EF4444',
  ];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    setState(() => _loading = true);
    final list = await _storage.listProjects();
    if (mounted) {
      setState(() {
        _projects = list;
        _loading = false;
      });
    }
  }

  void _openProject(StudioProject project) {
    final files = project.files.isEmpty
        ? project.generateFromVisualDesign()
        : Map<String, String>.from(project.files);
    final firstFile = files.containsKey('index.html')
        ? 'index.html'
        : files.keys.first;
    _codeCtrl.text = files[firstFile] ?? '';
    setState(() {
      _active = project.copyWith(files: files);
      _activePageIndex = 0;
      _activeFile = firstFile;
      _consoleLogs.clear();
    });
  }

  void _log(String msg) {
    setState(() {
      _consoleLogs.insert(
        0,
        '[${TimeOfDay.now().format(context)}] $msg',
      );
      if (_consoleLogs.length > 30) _consoleLogs.removeLast();
    });
  }

  Future<void> _saveActive() async {
    final proj = _active;
    if (proj == null) return;
    setState(() => _busy = true);
    try {
      await _storage.saveProject(proj);
      await _loadProjects();
      _log('Saved "${proj.name}" locally.');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project saved offline.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _buildAndRun({bool exportOnly = false}) async {
    final proj = _active;
    if (proj == null) return;
    setState(() => _busy = true);
    try {
      if (exportOnly) {
        await _storage.saveProject(proj);
        final built = await _storage.buildNexoraPackage(proj);
        _log('Built ${built.filePath} (${built.sizeBytes} B, SHA-256 ${built.sha256Hex.substring(0, 12)}...)');
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(built.filePath)],
            text: 'NEXORA Mini-App Package: ${proj.name}',
          ),
        );
      } else {
        final installer = ref.read(miniAppInstallerProvider);
        final built = await _storage.buildAndInstall(
          project: proj,
          installer: installer,
        );
        _log('Installed ${built.manifest.id} v${built.manifest.version}');
        if (mounted) {
          context.push('/miniapp/${Uri.encodeComponent(built.manifest.id)}');
        }
      }
    } catch (e) {
      _log('ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Build failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = ModuleTheme.of(context).paletteFor('miniapp_store').accent;
    final active = _active;

    if (active == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mini-App Studio'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          onPressed: _showTemplatePicker,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New App'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadProjects,
                child: ListView(
                  padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                  children: [
                    NexoraCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Create Mini-Apps Offline',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Use Beginner Mode to visually design pages and buttons without code, or switch to Advanced Mode for full HTML/CSS/JS editing and .nexora packaging.',
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    _openProject(StudioTemplates.blankWebApp()),
                                icon: const Icon(Icons.auto_awesome_outlined),
                                label: const Text('Starter App'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () =>
                                    _openProject(StudioTemplates.noteSaverApp()),
                                icon: const Icon(Icons.edit_note_rounded),
                                label: const Text('Notes Template'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => _openProject(
                                  StudioTemplates.arcadeGameStarter(),
                                ),
                                icon: const Icon(Icons.sports_esports_outlined),
                                label: const Text('Game Starter'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Saved Projects (${_projects.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (_projects.isEmpty)
                      const NexoraEmptyState(
                        icon: Icons.construction_rounded,
                        title: 'No Studio projects yet',
                        message:
                            'Pick a starter template above or tap New App to build your first .nexora mini-app.',
                      )
                    else
                      for (final p in _projects)
                        Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: accent.withValues(alpha: 0.16),
                              child: Icon(
                                p.appType == MiniAppType.game
                                    ? Icons.sports_esports_rounded
                                    : Icons.widgets_rounded,
                                color: accent,
                              ),
                            ),
                            title: Text(p.name),
                            subtitle: Text(
                              '${p.mode == StudioMode.beginner ? "Beginner" : "Advanced"} • v${p.version} • ${p.id}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              tooltip: 'Delete project',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () async {
                                await _storage.deleteProject(p.id);
                                await _loadProjects();
                              },
                            ),
                            onTap: () => _openProject(p),
                          ),
                        ),
                  ],
                ),
              ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to projects',
          onPressed: () => setState(() => _active = null),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          active.name,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Save',
            onPressed: _busy ? null : _saveActive,
            icon: const Icon(Icons.save_outlined),
          ),
          IconButton(
            tooltip: 'Export .nexora',
            onPressed: _busy ? null : () => _buildAndRun(exportOnly: true),
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            tooltip: 'Build & Run',
            onPressed: _busy ? null : () => _buildAndRun(exportOnly: false),
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: SegmentedButton<StudioMode>(
              segments: const [
                ButtonSegment(
                  value: StudioMode.beginner,
                  icon: Icon(Icons.dashboard_customize_outlined),
                  label: Text('Beginner'),
                ),
                ButtonSegment(
                  value: StudioMode.advanced,
                  icon: Icon(Icons.code_rounded),
                  label: Text('Advanced'),
                ),
              ],
              selected: {active.mode},
              onSelectionChanged: (sel) {
                final next = sel.first;
                final updatedFiles = next == StudioMode.advanced &&
                        active.mode == StudioMode.beginner
                    ? active.generateFromVisualDesign()
                    : active.files;
                _codeCtrl.text = updatedFiles[_activeFile] ?? '';
                setState(() {
                  _active = active.copyWith(mode: next, files: updatedFiles);
                });
              },
            ),
          ),
          Expanded(
            child: active.mode == StudioMode.beginner
                ? _buildBeginnerEditor(active)
                : _buildAdvancedEditor(active),
          ),
        ],
      ),
    );
  }

  Widget _buildBeginnerEditor(StudioProject proj) {
    final pages = proj.pages.isEmpty
        ? [const StudioPage(id: 'home', title: 'Home')]
        : proj.pages;
    final pageIdx = _activePageIndex.clamp(0, pages.length - 1);
    final currentPage = pages[pageIdx];

    return ListView(
      padding: const EdgeInsets.all(NexoraTokens.spaceMd),
      children: [
        NexoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'App Identity & Theme',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: proj.name,
                decoration: const InputDecoration(
                  labelText: 'App Name',
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _active = proj.copyWith(name: v)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: proj.id,
                decoration: const InputDecoration(
                  labelText: 'App ID (e.g. com.user.myapp)',
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _active = proj.copyWith(id: v)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final hex in _accentPalette)
                    ChoiceChip(
                      label: Text(hex),
                      selected: proj.themeColorHex == hex,
                      onSelected: (_) => setState(
                        () => _active = proj.copyWith(themeColorHex: hex),
                      ),
                    ),
                ],
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark Theme'),
                value: proj.darkMode,
                onChanged: (v) =>
                    setState(() => _active = proj.copyWith(darkMode: v)),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow Network Access'),
                value: proj.networkAllowed,
                onChanged: (v) =>
                    setState(() => _active = proj.copyWith(networkAllowed: v)),
              ),
              Text('Font size: ${proj.fontSizePx}px • Radius: ${proj.borderRadiusPx}px'),
              Slider(
                min: 12,
                max: 22,
                divisions: 10,
                value: proj.fontSizePx.toDouble(),
                onChanged: (v) => setState(
                  () => _active = proj.copyWith(fontSizePx: v.round()),
                ),
              ),
              Slider(
                min: 4,
                max: 28,
                divisions: 12,
                value: proj.borderRadiusPx.toDouble(),
                onChanged: (v) => setState(
                  () => _active = proj.copyWith(borderRadiusPx: v.round()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < pages.length; i++)
              ChoiceChip(
                label: Text(pages[i].title),
                selected: i == pageIdx,
                onSelected: (_) => setState(() => _activePageIndex = i),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: const Text('Page'),
              onPressed: () {
                final nextIdx = pages.length + 1;
                final updated = [
                  ...pages,
                  StudioPage(id: 'page$nextIdx', title: 'Page $nextIdx'),
                ];
                setState(() {
                  _active = proj.copyWith(pages: updated);
                  _activePageIndex = updated.length - 1;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Page Blocks (${currentPage.blocks.length})',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _addVisualBlock(proj, pages, pageIdx),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Add Block'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < currentPage.blocks.length; i++)
          Card(
            child: ListTile(
              title: Text(
                '${currentPage.blocks[i].type.name.toUpperCase()}: ${currentPage.blocks[i].label}',
              ),
              subtitle: currentPage.blocks[i].body.isNotEmpty
                  ? Text(
                      currentPage.blocks[i].body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        _editVisualBlock(proj, pages, pageIdx, i),
                  ),
                  IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      final nextBlocks = [...currentPage.blocks]..removeAt(i);
                      final nextPages = [...pages];
                      nextPages[pageIdx] =
                          currentPage.copyWith(blocks: nextBlocks);
                      setState(() => _active = proj.copyWith(pages: nextPages));
                    },
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : () => _buildAndRun(exportOnly: false),
          icon: const Icon(Icons.play_circle_outline_rounded),
          label: const Text('Preview & Run in NEXORA'),
        ),
      ],
    );
  }

  Widget _buildAdvancedEditor(StudioProject proj) {
    final files = proj.files;
    final fileNames = files.keys.toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              for (final name in fileNames)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: _activeFile == name,
                    onSelected: (_) {
                      _codeCtrl.text = files[name] ?? '';
                      setState(() => _activeFile = name);
                    },
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.note_add_outlined, size: 16),
                label: const Text('SDK Snippets'),
                onPressed: _showSdkSnippets,
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              controller: _codeCtrl,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Edit file contents...',
              ),
              onChanged: (text) {
                final nextFiles = Map<String, String>.from(files);
                nextFiles[_activeFile] = text;
                _active = proj.copyWith(files: nextFiles);
              },
            ),
          ),
        ),
        if (_consoleLogs.isNotEmpty)
          Container(
            height: 76,
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ListView(
              children: [
                for (final line in _consoleLogs)
                  Text(
                    line,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: Colors.greenAccent,
                    ),
                  ),
              ],
            ),
          )
        else
          const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _showTemplatePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('Blank Web App (Beginner)'),
              onTap: () {
                Navigator.pop(ctx);
                _openProject(StudioTemplates.blankWebApp());
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_note_rounded),
              title: const Text('Quick Note Saver (Storage)'),
              onTap: () {
                Navigator.pop(ctx);
                _openProject(StudioTemplates.noteSaverApp());
              },
            ),
            ListTile(
              leading: const Icon(Icons.sports_esports_outlined),
              title: const Text('HTML5 Canvas Game (Advanced)'),
              onTap: () {
                Navigator.pop(ctx);
                _openProject(StudioTemplates.arcadeGameStarter());
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addVisualBlock(
    StudioProject proj,
    List<StudioPage> pages,
    int pageIdx,
  ) async {
    final chosen = await showModalBottomSheet<VisualBlockType>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            for (final t in VisualBlockType.values)
              ListTile(
                title: Text(t.name.toUpperCase()),
                onTap: () => Navigator.pop(ctx, t),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    final nextBlock = VisualBlock(
      id: 'b_${DateTime.now().millisecondsSinceEpoch % 10000}',
      type: chosen,
      label: chosen == VisualBlockType.button ? 'Action' : 'New ${chosen.name}',
    );
    final nextPages = [...pages];
    nextPages[pageIdx] = pages[pageIdx].copyWith(
      blocks: [...pages[pageIdx].blocks, nextBlock],
    );
    setState(() => _active = proj.copyWith(pages: nextPages));
  }

  Future<void> _editVisualBlock(
    StudioProject proj,
    List<StudioPage> pages,
    int pageIdx,
    int blockIdx,
  ) async {
    final b = pages[pageIdx].blocks[blockIdx];
    final labelCtrl = TextEditingController(text: b.label);
    final bodyCtrl = TextEditingController(text: b.body);
    var action = b.action;
    final targetCtrl = TextEditingController(text: b.actionTarget);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Edit ${b.type.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: labelCtrl,
                  decoration: const InputDecoration(labelText: 'Label / Title'),
                ),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Body / Items / URL',
                  ),
                ),
                if (b.type == VisualBlockType.button) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<VisualButtonAction>(
                    initialValue: action,
                    decoration: const InputDecoration(labelText: 'Button Action'),
                    items: [
                      for (final a in VisualButtonAction.values)
                        DropdownMenuItem(value: a, child: Text(a.name)),
                    ],
                    onChanged: (v) => setDlg(() => action = v ?? action),
                  ),
                  TextField(
                    controller: targetCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Target (Page ID / Input ID / HTTPS URL)',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      final updatedBlock = b.copyWith(
        label: labelCtrl.text,
        body: bodyCtrl.text,
        action: action,
        actionTarget: targetCtrl.text,
      );
      final blocks = [...pages[pageIdx].blocks];
      blocks[blockIdx] = updatedBlock;
      final nextPages = [...pages];
      nextPages[pageIdx] = pages[pageIdx].copyWith(blocks: blocks);
      setState(() => _active = proj.copyWith(pages: nextPages));
    }
    labelCtrl.dispose();
    bodyCtrl.dispose();
    targetCtrl.dispose();
  }

  void _showSdkSnippets() {
    const snippets = {
      'App Info': 'const info = await Nexora.app.getInfo();',
      'Save Storage': 'await Nexora.storage.set("key", "value");',
      'Read Storage': 'const val = await Nexora.storage.get("key");',
      'Pick File': 'const file = await Nexora.files.pick();',
      'Share Text': 'await Nexora.share.open({ text: "Hello from NEXORA!" });',
      'Notify': 'await Nexora.notifications.request("Title", "Body");',
    };
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final e in snippets.entries)
              ListTile(
                title: Text(e.key),
                subtitle: Text(e.value),
                onTap: () {
                  Navigator.pop(ctx);
                  _codeCtrl.text = '${_codeCtrl.text}\n${e.value}';
                  if (_active != null) {
                    final nextFiles = Map<String, String>.from(_active!.files);
                    nextFiles[_activeFile] = _codeCtrl.text;
                    _active = _active!.copyWith(files: nextFiles);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
