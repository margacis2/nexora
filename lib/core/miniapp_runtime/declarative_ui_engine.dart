import 'dart:convert';

import 'package:material_ui/material_ui.dart';

/// Zero-dependency declarative native mini-app renderer (`rfw`-inspired).
///
/// Renders bounded, validated JSON widget trees into real native Flutter widgets
/// with reactive state, template interpolation (`{{key}}`), and safe actions.
/// Zero WebView memory overhead, zero new pub dependencies, zero code eval.
class DeclarativeUiSpec {
  const DeclarativeUiSpec({
    required this.id,
    required this.title,
    required this.initialState,
    required this.root,
  });

  final String id;
  final String title;
  final Map<String, dynamic> initialState;
  final Map<String, dynamic> root;

  static const int maxDepth = 12;
  static const int maxNodes = 250;

  static const Set<String> supportedNodeTypes = {
    'column',
    'row',
    'card',
    'text',
    'button',
    'textfield',
    'switch',
    'list',
    'divider',
    'spacer',
    'badge',
    'progress',
    'icon',
  };

  static DeclarativeUiSpec parseAndValidate(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Declarative UI spec must be a JSON object.');
    }
    final id = (decoded['id'] as String?)?.trim() ?? '';
    final title = (decoded['title'] as String?)?.trim() ?? '';
    final root = decoded['root'];
    if (id.isEmpty || title.isEmpty || root is! Map<String, dynamic>) {
      throw const FormatException('Spec requires "id", "title", and "root".');
    }
    final initialState = decoded['initialState'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(decoded['initialState'] as Map)
        : <String, dynamic>{};

    var count = 0;
    void walk(Map<String, dynamic> node, int depth) {
      if (depth > maxDepth) {
        throw const FormatException('Declarative UI exceeds max depth (12).');
      }
      count++;
      if (count > maxNodes) {
        throw const FormatException('Declarative UI exceeds max nodes (250).');
      }
      final type = (node['type'] as String?)?.trim().toLowerCase() ?? '';
      if (!supportedNodeTypes.contains(type)) {
        throw FormatException('Unsupported declarative node type "$type".');
      }
      final child = node['child'];
      if (child is Map<String, dynamic>) walk(child, depth + 1);
      final children = node['children'];
      if (children is List) {
        for (final c in children.whereType<Map<String, dynamic>>()) {
          walk(c, depth + 1);
        }
      }
      final itemTemplate = node['itemTemplate'];
      if (itemTemplate is Map<String, dynamic>) walk(itemTemplate, depth + 1);
    }

    walk(root, 0);
    return DeclarativeUiSpec(
      id: id,
      title: title,
      initialState: initialState,
      root: root,
    );
  }

  /// Replaces `{{key}}` tokens safely from the reactive state map.
  static String interpolate(String template, Map<String, dynamic> state) {
    return template.replaceAllMapped(
      RegExp(r'\{\{\s*([a-zA-Z0-9_.-]+)\s*\}\}'),
      (m) {
        final key = m.group(1) ?? '';
        final val = state[key];
        return val == null ? '' : val.toString();
      },
    );
  }

  /// Built-in zero-WebView Habit Tracker demo spec.
  static const String sampleHabitTrackerJson = '''
{
  "id": "nexora.native.habit-tracker",
  "title": "Daily Habit Tracker",
  "initialState": {
    "water": 3,
    "goal": 8,
    "walkDone": false,
    "readDone": false,
    "newHabit": "",
    "habits": ["10 min stretching", "No doomscrolling before bed"]
  },
  "root": {
    "type": "column",
    "spacing": 12,
    "children": [
      {
        "type": "card",
        "child": {
          "type": "column",
          "spacing": 8,
          "children": [
            { "type": "badge", "label": "NATIVE DECLARATIVE UI" },
            { "type": "text", "value": "Water: {{water}} / {{goal}} glasses", "style": "title" },
            { "type": "progress", "valueKey": "water", "maxKey": "goal" },
            {
              "type": "row",
              "spacing": 8,
              "children": [
                {
                  "type": "button",
                  "label": "+1 Glass",
                  "variant": "filled",
                  "action": { "type": "increment", "key": "water", "by": 1, "max": 20 }
                },
                {
                  "type": "button",
                  "label": "Reset",
                  "variant": "outlined",
                  "action": { "type": "set", "key": "water", "value": 0 }
                }
              ]
            }
          ]
        }
      },
      {
        "type": "card",
        "child": {
          "type": "column",
          "spacing": 4,
          "children": [
            { "type": "switch", "label": "20-minute walk", "key": "walkDone" },
            { "type": "divider" },
            { "type": "switch", "label": "Read 15 pages", "key": "readDone" }
          ]
        }
      },
      {
        "type": "card",
        "child": {
          "type": "column",
          "spacing": 8,
          "children": [
            { "type": "text", "value": "Custom Habits", "style": "title" },
            { "type": "textfield", "key": "newHabit", "hint": "Add a daily habit..." },
            {
              "type": "button",
              "label": "Add Habit",
              "variant": "filled",
              "action": { "type": "append_list", "listKey": "habits", "fromKey": "newHabit" }
            },
            {
              "type": "list",
              "key": "habits",
              "emptyText": "No custom habits yet."
            }
          ]
        }
      }
    ]
  }
}
''';
}

/// Renders a validated [DeclarativeUiSpec] node tree directly as native widgets.
class DeclarativeNodeRenderer extends StatefulWidget {
  const DeclarativeNodeRenderer({
    super.key,
    required this.spec,
    required this.state,
    required this.onStateChanged,
    this.onMessage,
  });

  final DeclarativeUiSpec spec;
  final Map<String, dynamic> state;
  final ValueChanged<Map<String, dynamic>> onStateChanged;
  final ValueChanged<String>? onMessage;

  @override
  State<DeclarativeNodeRenderer> createState() =>
      _DeclarativeNodeRendererState();
}

class _DeclarativeNodeRendererState extends State<DeclarativeNodeRenderer> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _update(void Function(Map<String, dynamic> next) mutate) {
    final next = Map<String, dynamic>.from(widget.state);
    mutate(next);
    widget.onStateChanged(next);
  }

  void _dispatchAction(Map<String, dynamic>? action) {
    if (action == null) return;
    final type = (action['type'] as String?) ?? '';
    switch (type) {
      case 'set':
        final key = (action['key'] as String?) ?? '';
        if (key.isEmpty) return;
        _update((s) => s[key] = action['value']);
      case 'increment':
        final key = (action['key'] as String?) ?? '';
        if (key.isEmpty) return;
        final by = (action['by'] as num?) ?? 1;
        final max = (action['max'] as num?) ?? 9999;
        _update((s) {
          final current = (s[key] as num?) ?? 0;
          s[key] = (current + by).clamp(0, max).toInt();
        });
      case 'toggle':
        final key = (action['key'] as String?) ?? '';
        if (key.isEmpty) return;
        _update((s) => s[key] = !(s[key] == true));
      case 'append_list':
        final listKey = (action['listKey'] as String?) ?? '';
        final fromKey = (action['fromKey'] as String?) ?? '';
        if (listKey.isEmpty || fromKey.isEmpty) return;
        final raw = (widget.state[fromKey] as String?)?.trim() ?? '';
        if (raw.isEmpty) return;
        _update((s) {
          final list = (s[listKey] is List)
              ? List<dynamic>.from(s[listKey] as List)
              : <dynamic>[];
          list.add(raw);
          s[listKey] = list;
          s[fromKey] = '';
        });
        _controllers[fromKey]?.clear();
      case 'remove_at':
        final listKey = (action['listKey'] as String?) ?? '';
        final index = (action['index'] as num?)?.toInt() ?? -1;
        if (listKey.isEmpty || index < 0) return;
        _update((s) {
          if (s[listKey] is List) {
            final list = List<dynamic>.from(s[listKey] as List);
            if (index < list.length) list.removeAt(index);
            s[listKey] = list;
          }
        });
      case 'clear':
        final key = (action['key'] as String?) ?? '';
        if (key.isEmpty) return;
        _update((s) => s[key] = action['value'] ?? '');
      case 'snack':
        final msg = DeclarativeUiSpec.interpolate(
          (action['message'] as String?) ?? '',
          widget.state,
        );
        if (msg.isNotEmpty) widget.onMessage?.call(msg);
    }
  }

  Widget _buildNode(BuildContext context, Map<String, dynamic> node) {
    final theme = Theme.of(context);
    final type = (node['type'] as String?)?.toLowerCase() ?? '';
    switch (type) {
      case 'column':
        final spacing = ((node['spacing'] as num?) ?? 8).toDouble();
        final children = ((node['children'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0 && spacing > 0) SizedBox(height: spacing),
              _buildNode(context, children[i]),
            ],
          ],
        );
      case 'row':
        final spacing = ((node['spacing'] as num?) ?? 8).toDouble();
        final children = ((node['children'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [for (final c in children) _buildNode(context, c)],
        );
      case 'card':
        final child = node['child'];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: child is Map<String, dynamic>
                ? _buildNode(context, child)
                : const SizedBox.shrink(),
          ),
        );
      case 'text':
        final value = DeclarativeUiSpec.interpolate(
          (node['value'] as String?) ?? '',
          widget.state,
        );
        final styleName = (node['style'] as String?) ?? 'body';
        final style = switch (styleName) {
          'headline' => theme.textTheme.headlineSmall,
          'title' => theme.textTheme.titleMedium,
          'caption' => theme.textTheme.bodySmall,
          _ => theme.textTheme.bodyMedium,
        };
        return Text(value, style: style);
      case 'badge':
        final label = DeclarativeUiSpec.interpolate(
          (node['label'] as String?) ?? '',
          widget.state,
        );
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      case 'button':
        final label = DeclarativeUiSpec.interpolate(
          (node['label'] as String?) ?? 'Action',
          widget.state,
        );
        final variant = (node['variant'] as String?) ?? 'filled';
        final action = node['action'] is Map<String, dynamic>
            ? node['action'] as Map<String, dynamic>
            : null;
        if (variant == 'outlined') {
          return OutlinedButton(
            onPressed: () => _dispatchAction(action),
            child: Text(label),
          );
        }
        return FilledButton(
          onPressed: () => _dispatchAction(action),
          child: Text(label),
        );
      case 'textfield':
        final key = (node['key'] as String?) ?? 'input';
        final hint = (node['hint'] as String?) ?? '';
        final ctrl = _controllers.putIfAbsent(
          key,
          () => TextEditingController(text: (widget.state[key] ?? '').toString()),
        );
        return TextField(
          controller: ctrl,
          decoration: InputDecoration(hintText: hint, isDense: true),
          onChanged: (v) => _update((s) => s[key] = v),
        );
      case 'switch':
        final key = (node['key'] as String?) ?? '';
        final label = (node['label'] as String?) ?? key;
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          value: widget.state[key] == true,
          onChanged: (v) => _update((s) => s[key] = v),
        );
      case 'progress':
        final vKey = (node['valueKey'] as String?) ?? '';
        final mKey = (node['maxKey'] as String?) ?? '';
        final val = (widget.state[vKey] as num?)?.toDouble() ?? 0;
        final max = (widget.state[mKey] as num?)?.toDouble() ?? 1;
        final ratio = max <= 0 ? 0.0 : (val / max).clamp(0.0, 1.0);
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: ratio, minHeight: 8),
        );
      case 'list':
        final key = (node['key'] as String?) ?? '';
        final emptyText = (node['emptyText'] as String?) ?? 'Empty list.';
        final items = widget.state[key] is List
            ? (widget.state[key] as List)
            : const <dynamic>[];
        if (items.isEmpty) {
          return Text(emptyText, style: theme.textTheme.bodySmall);
        }
        return Column(
          children: [
            for (var i = 0; i < items.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.check_circle_outline, size: 18),
                title: Text(items[i].toString()),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () => _dispatchAction({
                    'type': 'remove_at',
                    'listKey': key,
                    'index': i,
                  }),
                ),
              ),
          ],
        );
      case 'divider':
        return const Divider(height: 1);
      case 'spacer':
        return SizedBox(height: ((node['size'] as num?) ?? 8).toDouble());
      case 'icon':
        return Icon(_iconFor((node['name'] as String?) ?? 'star'), size: 22);
      default:
        return const SizedBox.shrink();
    }
  }

  IconData _iconFor(String name) => switch (name) {
        'check' => Icons.check_circle_rounded,
        'heart' => Icons.favorite_rounded,
        'bolt' => Icons.bolt_rounded,
        'timer' => Icons.timer_rounded,
        _ => Icons.star_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return _buildNode(context, widget.spec.root);
  }
}
