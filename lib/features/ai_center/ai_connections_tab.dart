import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import 'ai_presets.dart';
import 'ai_server_manager.dart';
import 'nexora_llama_ffi.dart';

class AiConnectionsTab extends StatefulWidget {
  const AiConnectionsTab({
    super.key,
    required this.providers,
    required this.nCtx,
    required this.nThreads,
    required this.temperature,
    required this.optionalLlamaPath,
    required this.deviceTotalRamBytes,
    required this.onSaveRuntimePrefs,
    required this.onAddProvider,
    required this.onDeleteProvider,
    required this.onRepairNativeModule,
    required this.onClearAllAiData,
  });

  final List<AiProvider> providers;
  final int nCtx;
  final int nThreads;
  final double temperature;
  final String? optionalLlamaPath;
  final int deviceTotalRamBytes;
  final Future<void> Function(int nCtx, int nThreads, double temperature)
      onSaveRuntimePrefs;
  final Future<void> Function({
    required String name,
    required String kind,
    required String baseUrl,
    required String modelName,
    String? apiKey,
  }) onAddProvider;
  final Future<void> Function(AiProvider provider) onDeleteProvider;
  final Future<void> Function() onRepairNativeModule;
  final Future<void> Function() onClearAllAiData;

  @override
  State<AiConnectionsTab> createState() => _AiConnectionsTabState();
}

class _AiConnectionsTabState extends State<AiConnectionsTab> {
  ServerScenario _scenario = ServerScenario.termuxSameDevice;
  AiCloudPreset _serverPreset = AiPresetsCatalog.serverPresets.first;
  final TextEditingController _srvNameCtrl =
      TextEditingController(text: 'Termux llama-server');
  final TextEditingController _srvUrlCtrl =
      TextEditingController(text: 'http://127.0.0.1:8080/v1');
  final TextEditingController _srvKeyCtrl = TextEditingController();
  final TextEditingController _srvModelCtrl =
      TextEditingController(text: 'local-gguf');
  ServerTestResult? _srvTest;
  bool _testingSrv = false;

  AiCloudPreset _cloudPreset = AiPresetsCatalog.cloudPresets.first;
  final TextEditingController _cloudUrlCtrl = TextEditingController(
    text: AiPresetsCatalog.cloudPresets.first.baseUrl,
  );
  final TextEditingController _cloudKeyCtrl = TextEditingController();
  final TextEditingController _cloudModelCtrl = TextEditingController(
    text: AiPresetsCatalog.cloudPresets.first.defaultModel,
  );
  ServerTestResult? _cloudTest;
  bool _testingCloud = false;

  @override
  void dispose() {
    _srvNameCtrl.dispose();
    _srvUrlCtrl.dispose();
    _srvKeyCtrl.dispose();
    _srvModelCtrl.dispose();
    _cloudUrlCtrl.dispose();
    _cloudKeyCtrl.dispose();
    _cloudModelCtrl.dispose();
    super.dispose();
  }

  Future<void> _testServer() async {
    if (AiServerManager.isInsecureRemoteHttp(_srvUrlCtrl.text)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Unencrypted Remote HTTP'),
          content: const Text(
            'This remote server uses plain HTTP. Do not send API keys or sensitive data over untrusted networks. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Test Anyway'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() {
      _testingSrv = true;
      _srvTest = null;
    });
    final res = await AiServerManager.testServerConnection(
      kind: _serverPreset.kind,
      baseUrl: _srvUrlCtrl.text,
      apiKey: _srvKeyCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _testingSrv = false;
      _srvTest = res;
      if (res.models.isNotEmpty) {
        _srvModelCtrl.text = res.models.first;
      }
    });
  }

  Future<void> _testCloud() async {
    setState(() {
      _testingCloud = true;
      _cloudTest = null;
    });
    final res = await AiServerManager.testServerConnection(
      kind: _cloudPreset.kind,
      baseUrl: _cloudUrlCtrl.text,
      apiKey: _cloudKeyCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _testingCloud = false;
      _cloudTest = res;
      if (res.models.isNotEmpty) {
        _cloudModelCtrl.text = res.models.first;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final diag = NexoraLlamaFfiEngine.diagnose(
      optionalModulePath: widget.optionalLlamaPath,
    );
    final termuxCompat = AiServerManager.checkTermuxHostCompatibility(
      isArm64: diag.abi.contains('arm64'),
      totalRamBytes: widget.deviceTotalRamBytes,
    );
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // 1. Native Runtime Diagnostics
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      diag.isAvailable
                          ? Icons.verified_outlined
                          : Icons.warning_amber_rounded,
                      color: diag.isAvailable ? Colors.green : cs.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'On-Device GGUF Runtime (${diag.abi})',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  diag.isAvailable
                      ? 'Loaded from ${diag.source} • ${diag.verifiedSymbols.length}/${NexoraLlamaFfiEngine.requiredSymbols.length} symbols verified'
                      : (diag.error ?? 'libnexora_llama.so not loaded'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: widget.onRepairNativeModule,
                      icon: const Icon(Icons.build_circle_outlined, size: 18),
                      label: const Text('Verify / Download Runtime'),
                    ),
                    Chip(label: Text('Ctx: ${widget.nCtx}')),
                    Chip(label: Text('Threads: ${widget.nThreads}')),
                    Chip(
                      label: Text(
                        'Temp: ${widget.temperature.toStringAsFixed(1)}',
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: widget.nThreads.toDouble().clamp(1, 8),
                  min: 1,
                  max: 8,
                  divisions: 7,
                  label: 'Threads: ${widget.nThreads}',
                  onChanged: (v) => widget.onSaveRuntimePrefs(
                    widget.nCtx,
                    v.round(),
                    widget.temperature,
                  ),
                ),
                Slider(
                  value: widget.nCtx.toDouble().clamp(512, 8192),
                  min: 512,
                  max: 8192,
                  divisions: 15,
                  label: 'Context: ${widget.nCtx}',
                  onChanged: (v) => widget.onSaveRuntimePrefs(
                    (v / 512).round() * 512,
                    widget.nThreads,
                    widget.temperature,
                  ),
                ),
                Slider(
                  value: widget.temperature.clamp(0.0, 1.5),
                  min: 0.0,
                  max: 1.5,
                  divisions: 15,
                  label: 'Temp: ${widget.temperature.toStringAsFixed(1)}',
                  onChanged: (v) => widget.onSaveRuntimePrefs(
                    widget.nCtx,
                    widget.nThreads,
                    v,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 2. Termux & My Server Setup
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Server & Android Termux',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  termuxCompat.summary,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in ServerScenario.values)
                      ChoiceChip(
                        label: Text(s.title),
                        selected: _scenario == s,
                        onSelected: (_) => setState(() {
                          _scenario = s;
                          _srvUrlCtrl.text = s.exampleUrl;
                          _srvNameCtrl.text = s.title;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ExpansionTile(
                  initiallyExpanded: true,
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Termux Setup Guide (Local & Network/LAN)'),
                  children: [
                    _TermuxCommandBox(
                      title: '1. Install llama.cpp & download model',
                      command: AiServerManager.termuxLlamaCppCommands,
                      bg: cs.surfaceContainerHighest,
                    ),
                    const SizedBox(height: 8),
                    _TermuxCommandBox(
                      title: '2A. Run Locally (This Phone: http://127.0.0.1:8080/v1)',
                      command: AiServerManager.termuxLocalServeCommand,
                      bg: cs.surfaceContainerHighest,
                    ),
                    const SizedBox(height: 8),
                    _TermuxCommandBox(
                      title: '2B. Run on Wi-Fi Network / LAN (http://<LAN-IP>:8080/v1)',
                      command: AiServerManager.termuxLanServeCommand,
                      bg: cs.surfaceContainerHighest,
                    ),
                    const SizedBox(height: 8),
                    _TermuxCommandBox(
                      title: '3. Or use Ollama (Local & LAN)',
                      command: AiServerManager.termuxOllamaCommands,
                      bg: cs.surfaceContainerHighest,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<AiCloudPreset>(
                  initialValue: _serverPreset,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Server Protocol',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final p in AiPresetsCatalog.serverPresets)
                      DropdownMenuItem(value: p, child: Text(p.label)),
                  ],
                  onChanged: (p) {
                    if (p == null) return;
                    setState(() {
                      _serverPreset = p;
                      _srvUrlCtrl.text = p.baseUrl;
                      _srvModelCtrl.text = p.defaultModel;
                    });
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _srvNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Server Name',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _srvUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Server URL (e.g. http://127.0.0.1:8080/v1)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _srvModelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Model Name',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _srvKeyCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'API Key (optional)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _testingSrv ? null : _testServer,
                      icon: const Icon(Icons.network_check),
                      label: Text(_testingSrv ? 'Testing...' : 'Test & Discover'),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        await widget.onAddProvider(
                          name: _srvNameCtrl.text.trim().isEmpty
                              ? _serverPreset.label
                              : _srvNameCtrl.text.trim(),
                          kind: _serverPreset.kind,
                          baseUrl: _srvUrlCtrl.text.trim(),
                          modelName: _srvModelCtrl.text.trim(),
                          apiKey: _srvKeyCtrl.text.trim(),
                        );
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Server'),
                    ),
                  ],
                ),
                if (_srvTest != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _srvTest!.ok
                        ? 'Connected (${_srvTest!.latencyMs}ms)${_srvTest!.serverVersion != null ? " • v${_srvTest!.serverVersion}" : ""} • ${_srvTest!.models.length} models'
                        : 'Error (${_srvTest!.latencyMs}ms): ${_srvTest!.error}',
                    style: TextStyle(
                      color: _srvTest!.ok ? Colors.green : cs.error,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 3. Cloud API Manager
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cloud API Providers (BYO Key)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'API keys are stored in Android Keystore secure storage and never logged. Cloud mode never runs automatically from local mode.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AiCloudPreset>(
                  initialValue: _cloudPreset,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Provider',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final p in AiPresetsCatalog.cloudPresets)
                      DropdownMenuItem(value: p, child: Text(p.label)),
                  ],
                  onChanged: (p) {
                    if (p == null) return;
                    setState(() {
                      _cloudPreset = p;
                      _cloudUrlCtrl.text = p.baseUrl;
                      _cloudModelCtrl.text = p.defaultModel;
                    });
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _cloudUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Base URL',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _cloudKeyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'API Key',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _cloudModelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Model ID',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _testingCloud ? null : _testCloud,
                      icon: const Icon(Icons.cloud_done_outlined),
                      label: Text(_testingCloud ? 'Testing...' : 'Test & Fetch Models'),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        await widget.onAddProvider(
                          name: _cloudPreset.label,
                          kind: _cloudPreset.kind,
                          baseUrl: _cloudUrlCtrl.text.trim(),
                          modelName: _cloudModelCtrl.text.trim(),
                          apiKey: _cloudKeyCtrl.text.trim(),
                        );
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Cloud Provider'),
                    ),
                  ],
                ),
                if (_cloudTest != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _cloudTest!.ok
                        ? 'Connected (${_cloudTest!.latencyMs}ms) • ${_cloudTest!.models.length} models'
                        : 'Error: ${_cloudTest!.error}',
                    style: TextStyle(
                      color: _cloudTest!.ok ? Colors.green : cs.error,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // 4. Saved Providers
        if (widget.providers.isNotEmpty) ...[
          Text(
            'Saved Connections (${widget.providers.length})',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          for (final prov in widget.providers)
            Card(
              child: ListTile(
                leading: Icon(
                  prov.kind.startsWith('cloud_')
                      ? Icons.cloud_outlined
                      : Icons.dns_outlined,
                ),
                title: Text(prov.name),
                subtitle: Text(
                  '${prov.modelName ?? ''} • ${prov.baseUrl ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => widget.onDeleteProvider(prov),
                ),
              ),
            ),
        ],

        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: widget.onClearAllAiData,
          icon: Icon(Icons.delete_forever_outlined, color: cs.error),
          label: Text(
            'Delete All Local AI Data',
            style: TextStyle(color: cs.error),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _TermuxCommandBox extends StatelessWidget {
  const _TermuxCommandBox({
    required this.title,
    required this.command,
    required this.bg,
  });

  final String title;
  final String command;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy, size: 16),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: command));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Copied: $title')),
                  );
                },
              ),
            ],
          ),
          SelectableText(
            command,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
