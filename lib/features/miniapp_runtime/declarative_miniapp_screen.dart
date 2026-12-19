import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/design/design_system.dart';
import '../../core/miniapp_runtime/declarative_ui_engine.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Host screen for zero-WebView declarative native mini-apps (`v0.2`).
///
/// Persists reactive app state per `spec.id` in Drift's isolated
/// `MiniAppStorage` table and lets developers inspect/edit the JSON spec live.
class DeclarativeMiniAppScreen extends ConsumerStatefulWidget {
  const DeclarativeMiniAppScreen({
    super.key,
    this.initialSpecJson = DeclarativeUiSpec.sampleHabitTrackerJson,
  });

  final String initialSpecJson;

  @override
  ConsumerState<DeclarativeMiniAppScreen> createState() =>
      _DeclarativeMiniAppScreenState();
}

class _DeclarativeMiniAppScreenState
    extends ConsumerState<DeclarativeMiniAppScreen> {
  static const String _storageKey = 'declarative_state_v1';

  late String _rawSpec;
  late DeclarativeUiSpec _spec;
  Map<String, dynamic> _state = {};
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _rawSpec = widget.initialSpecJson;
    _spec = DeclarativeUiSpec.parseAndValidate(_rawSpec);
    _state = Map<String, dynamic>.from(_spec.initialState);
    _hydrateState();
  }

  Future<void> _hydrateState() async {
    final db = ref.read(appDatabaseProvider);
    final row = await (db.select(db.miniAppStorage)
          ..where((t) =>
              t.appId.equals(_spec.id) & t.storageKey.equals(_storageKey)))
        .getSingleOrNull();
    if (!mounted) return;
    if (row != null) {
      try {
        final decoded = jsonDecode(row.storageValue);
        if (decoded is Map<String, dynamic>) {
          setState(() {
            _state = {..._spec.initialState, ...decoded};
            _ready = true;
          });
          return;
        }
      } catch (_) {}
    }
    setState(() => _ready = true);
  }

  Future<void> _persistState(Map<String, dynamic> next) async {
    setState(() => _state = next);
    final db = ref.read(appDatabaseProvider);
    await db.into(db.miniAppStorage).insertOnConflictUpdate(
          MiniAppStorageCompanion.insert(
            appId: _spec.id,
            storageKey: _storageKey,
            storageValue: jsonEncode(next),
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> _editSpecJson() async {
    final ctrl = TextEditingController(text: _rawSpec);
    String? error;
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Declarative UI JSON',
                  style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 260,
                child: TextField(
                  controller: ctrl,
                  maxLines: null,
                  expands: true,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 6),
                Text(error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
              ],
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  try {
                    final parsed = DeclarativeUiSpec.parseAndValidate(ctrl.text);
                    setState(() {
                      _rawSpec = ctrl.text;
                      _spec = parsed;
                      _state = Map<String, dynamic>.from(parsed.initialState);
                    });
                    Navigator.of(ctx).pop();
                    _hydrateState();
                  } catch (e) {
                    setSheetState(() => error = e.toString());
                  }
                },
                child: const Text('Apply Spec'),
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_spec.title),
        actions: [
          IconButton(
            tooltip: 'Edit JSON spec',
            icon: const Icon(Icons.code_rounded),
            onPressed: _editSpecJson,
          ),
        ],
      ),
      body: !_ready
          ? const Padding(
              padding: EdgeInsets.all(NexoraShapes.spaceMd),
              child: NexoraSkeletonBox(height: 180),
            )
          : ListView(
              padding: const EdgeInsets.all(NexoraShapes.spaceMd),
              children: [
                DeclarativeNodeRenderer(
                  spec: _spec,
                  state: _state,
                  onStateChanged: _persistState,
                  onMessage: (msg) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(msg)));
                  },
                ),
              ],
            ),
    );
  }
}
