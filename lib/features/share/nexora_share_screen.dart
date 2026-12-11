import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/nexora_theme.dart';
import '../../platform/android/nexora_share_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Local-network device discovery (mDNS/NSD), SHA-256 verified TCP file sharing,
/// and Multi-Device Screen Ecosystem console.
class NexoraShareScreen extends StatefulWidget {
  const NexoraShareScreen({super.key});

  @override
  State<NexoraShareScreen> createState() => _NexoraShareScreenState();
}

class _NexoraShareScreenState extends State<NexoraShareScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _bridge = NexoraShareBridge.instance;

  bool _receiving = false;
  int? _receiverPort;
  String _pairingPin = '${1000 + Random().nextInt(9000)}';
  bool _discovering = false;
  final List<SharePeer> _peers = [];
  final List<ReceivedShareFile> _received = [];
  ShareTransferProgress? _progress;
  String? _statusMsg;

  // Multi-device screen session state
  bool _screenSessionActive = false;
  String _screenPeerName = '';

  @override
  void initState() {
    super.initState();
    _bridge.onPeerFound = (peer) {
      if (!mounted) return;
      setState(() {
        _peers.removeWhere((p) => p.host == peer.host && p.port == peer.port);
        _peers.add(peer);
      });
    };
    _bridge.onPeerLost = (name) {
      if (!mounted) return;
      setState(() => _peers.removeWhere((p) => p.name == name));
    };
    _bridge.onProgress = (prog) {
      if (!mounted) return;
      setState(() => _progress = prog);
    };
    _bridge.onFileReceived = (file) {
      if (!mounted) return;
      setState(() {
        _received.insert(0, file);
        _statusMsg = 'Received ${file.fileName} (SHA-256 verified)';
      });
    };
  }

  @override
  void dispose() {
    _bridge.stopDiscovery();
    _bridge.stopReceiver();
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _toggleReceiver() async {
    if (_receiving) {
      await _bridge.stopReceiver();
      setState(() {
        _receiving = false;
        _receiverPort = null;
      });
    } else {
      final pin = '${1000 + Random().nextInt(9000)}';
      final port = await _bridge.startReceiver(
        deviceName: 'NEXORA-${pin.substring(0, 2)}',
        pairingCode: pin,
      );
      if (mounted) {
        setState(() {
          _pairingPin = pin;
          _receiving = port != null;
          _receiverPort = port;
          _statusMsg = port != null
              ? 'Advertising on LAN port $port (PIN $pin)'
              : 'Receiver runs on Android devices over local Wi-Fi.';
        });
      }
    }
  }

  Future<void> _toggleDiscovery() async {
    if (_discovering) {
      await _bridge.stopDiscovery();
      setState(() => _discovering = false);
    } else {
      _peers.clear();
      await _bridge.startDiscovery();
      setState(() => _discovering = true);
    }
  }

  Future<void> _sendToPeer(SharePeer peer) async {
    final pinCtrl = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Pair with ${peer.name}'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Enter 4-digit PIN shown on receiver',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim()),
            child: const Text('Pick File & Send'),
          ),
        ],
      ),
    );
    pinCtrl.dispose();
    if (pin == null || pin.isEmpty) return;

    final picked = await FilePicker.pickFile();
    if (picked == null || picked.path == null || picked.path!.isEmpty) return;

    try {
      setState(() => _statusMsg = 'Sending ${picked.name}...');
      final res = await _bridge.sendFile(
        host: peer.host,
        port: peer.port,
        filePath: picked.path!,
        pairingCode: pin,
      );
      if (mounted) {
        setState(() {
          _progress = null;
          _statusMsg = res?['ok'] == true
              ? 'Sent ${picked.name} (${res?['bytes']} B) verified!'
              : 'Transfer requires Android local Wi-Fi.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _progress = null;
          _statusMsg = 'Transfer failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NEXORA Share & Devices'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Local Share'),
            Tab(text: 'Screen Ecosystem'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ResponsivePageContainer(
            child: ListView(
              padding: const EdgeInsets.all(NexoraTokens.spaceMd),
              children: [
                NexoraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Receive Files (Offline LAN)',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Switch(
                            value: _receiving,
                            onChanged: (_) => _toggleReceiver(),
                          ),
                        ],
                      ),
                      Text(
                        _receiving
                            ? 'Pairing PIN: $_pairingPin • Port: $_receiverPort'
                            : 'Uses mDNS (_nexora._tcp.) + SHA-256 verified TCP sockets. Zero cloud uploads.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (_progress != null)
                  NexoraCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sending ${_progress!.fileName}'),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: _progress!.total > 0
                              ? _progress!.sent / _progress!.total
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(_progress!.bps / 1024).toStringAsFixed(1)} KB/s',
                        ),
                      ],
                    ),
                  ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _statusMsg!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: NexoraSectionHeader(
                        title: 'Nearby NEXORA Devices',
                        subtitle: 'Same Wi-Fi / Hotspot LAN',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _toggleDiscovery,
                      icon: Icon(
                        _discovering ? Icons.stop_rounded : Icons.radar_rounded,
                      ),
                      label: Text(_discovering ? 'Stop' : 'Scan'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_peers.isEmpty)
                  const NexoraEmptyState(
                    icon: Icons.devices_rounded,
                    title: 'No nearby devices found yet',
                    message:
                        'Turn on Receive Files on the other NEXORA device on the same Wi-Fi network, then tap Scan.',
                  )
                else
                  for (final peer in _peers)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.phone_android_rounded),
                        title: Text(peer.name),
                        subtitle: Text('${peer.host}:${peer.port}'),
                        trailing: FilledButton(
                          onPressed: () => _sendToPeer(peer),
                          child: const Text('Send File'),
                        ),
                      ),
                    ),
                if (_received.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const NexoraSectionHeader(
                    title: 'Received Files',
                    subtitle: 'Saved to Downloads/Nexora/Share',
                  ),
                  for (final f in _received)
                    ListTile(
                      leading: const Icon(Icons.check_circle_outline_rounded),
                      title: Text(f.fileName),
                      subtitle: Text(
                        '${(f.size / 1024).toStringAsFixed(1)} KB • SHA-256 ${f.sha256.substring(0, 12)}...',
                      ),
                    ),
                ],
              ],
            ),
          ),
          ResponsivePageContainer(
            child: ListView(
              padding: const EdgeInsets.all(NexoraTokens.spaceMd),
              children: [
                if (_screenSessionActive)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: ListTile(
                      leading: const Icon(Icons.cast_connected_rounded),
                      title: Text('Active Presentation Session: $_screenPeerName'),
                      subtitle: const Text('Explicit user consent active'),
                      trailing: FilledButton(
                        onPressed: () => setState(() {
                          _screenSessionActive = false;
                          _screenPeerName = '';
                        }),
                        child: const Text('Disconnect'),
                      ),
                    ),
                  ),
                const NexoraCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Multi-Device Screen Ecosystem (Architecture)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '• Supported model: One-to-one local presentation mirroring and remote viewing via Android MediaProjection + local WebRTC/socket streams with explicit per-session approval and an active-session disconnect banner.\n'
                        '• Platform boundary: Android cannot physically merge separate phones into one unified extended OS desktop. NEXORA documents this boundary clearly and focuses on consented mirroring and fast LAN file/state handoff.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _screenSessionActive
                      ? null
                      : () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Start Presentation Preview?'),
                              content: const Text(
                                'Local screen/presentation sessions always require explicit approval and show a persistent disconnect banner.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Approve Session'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true && mounted) {
                            setState(() {
                              _screenSessionActive = true;
                              _screenPeerName = 'Local Preview Host';
                            });
                          }
                        },
                  icon: const Icon(Icons.present_to_all_rounded),
                  label: const Text('Test Consent & Active Session Banner'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
