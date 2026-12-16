import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'miniapp_shell_settings.dart';

/// Persisted edge-docked position for [NexoraEdgeFloatingControl].
class FloatingHandlePosition {
  const FloatingHandlePosition({
    this.snapRight = true,
    this.dyFraction = 0.22,
  });

  final bool snapRight;
  final double dyFraction;

  FloatingHandlePosition clamped() => FloatingHandlePosition(
        snapRight: snapRight,
        dyFraction: dyFraction.clamp(0.06, 0.84),
      );

  String encode() => jsonEncode({
        'snapRight': snapRight,
        'dyFraction': dyFraction.clamp(0.06, 0.84),
      });

  static FloatingHandlePosition decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const FloatingHandlePosition();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return FloatingHandlePosition(
        snapRight: map['snapRight'] as bool? ?? true,
        dyFraction: ((map['dyFraction'] as num?)?.toDouble() ?? 0.22),
      ).clamped();
    } catch (_) {
      return const FloatingHandlePosition();
    }
  }
}

/// Computes the nearest screen edge and clamped vertical fraction after a drag.
FloatingHandlePosition computeEdgeSnapPosition({
  required Offset offset,
  required Size areaSize,
  double handleWidth = 26,
  double handleHeight = 46,
}) {
  final centerX = offset.dx + handleWidth / 2;
  final snapRight = centerX >= areaSize.width / 2;
  final usableH = (areaSize.height - handleHeight).clamp(1.0, double.infinity);
  final fraction = (offset.dy / usableH).clamp(0.06, 0.84);
  return FloatingHandlePosition(
    snapRight: snapRight,
    dyFraction: fraction,
  );
}

/// Compact, draggable, edge-snapping NEXORA handle for full-screen webapps.
///
/// Sits collapsed at the left or right screen edge (~26x46 dp) so it never
/// blocks messaging headers, chats, or message composers; expands on tap;
/// dims gently while scrolling; hides automatically when keyboard, fullscreen
/// media, or dialogs are open.
class NexoraEdgeFloatingControl extends StatefulWidget {
  const NexoraEdgeFloatingControl({
    super.key,
    required this.visible,
    required this.dimmed,
    required this.position,
    required this.appearance,
    required this.useLightweightFallback,
    required this.onPositionChanged,
    required this.onBack,
    required this.onMinimizeHome,
    required this.onOpenMenu,
    required this.onHideHandle,
  });

  final bool visible;
  final bool dimmed;
  final FloatingHandlePosition position;
  final MiniAppShellAppearance appearance;
  final bool useLightweightFallback;
  final ValueChanged<FloatingHandlePosition> onPositionChanged;
  final VoidCallback onBack;
  final VoidCallback onMinimizeHome;
  final VoidCallback onOpenMenu;
  final VoidCallback onHideHandle;

  @override
  State<NexoraEdgeFloatingControl> createState() =>
      _NexoraEdgeFloatingControlState();
}

class _NexoraEdgeFloatingControlState extends State<NexoraEdgeFloatingControl> {
  static const double _handleWidth = 30;
  static const double _handleHeight = 46;
  static const double _edgeInset = 6;

  bool _expanded = false;
  Offset? _dragOffset;
  Timer? _autoCollapseTimer;

  @override
  void didUpdateWidget(covariant NexoraEdgeFloatingControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!widget.visible || widget.dimmed) && _expanded) {
      _autoCollapseTimer?.cancel();
      _expanded = false;
    }
  }

  @override
  void dispose() {
    _autoCollapseTimer?.cancel();
    super.dispose();
  }

  void _toggleExpanded() {
    _autoCollapseTimer?.cancel();
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      _autoCollapseTimer = Timer(const Duration(seconds: 5), () {
        if (mounted && _expanded) {
          setState(() => _expanded = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context);
    final isLightGlass =
        widget.appearance == MiniAppShellAppearance.liquidGlass &&
            theme.brightness == Brightness.light;
    final fgColor = widget.appearance == MiniAppShellAppearance.material
        ? theme.colorScheme.onSurface
        : (isLightGlass ? Colors.black87 : Colors.white);

    final targetOpacity = !widget.visible
        ? 0.0
        : (_expanded || _dragOffset != null)
            ? 1.0
            : (widget.dimmed ? 0.25 : 0.88);

    return LayoutBuilder(
      builder: (context, constraints) {
        final area = Size(constraints.maxWidth, constraints.maxHeight);
        final usableH =
            (area.height - _handleHeight).clamp(1.0, double.infinity);

        final double top;
        final double? left;
        final double? right;

        if (_dragOffset != null) {
          top = _dragOffset!.dy.clamp(12.0, usableH - 12.0);
          left = _dragOffset!.dx.clamp(
            _edgeInset,
            (area.width - _handleWidth - _edgeInset).clamp(_edgeInset, area.width),
          );
          right = null;
        } else {
          final clamped = widget.position.clamped();
          top = (clamped.dyFraction * usableH).clamp(12.0, usableH - 12.0);
          left = clamped.snapRight ? null : _edgeInset;
          right = clamped.snapRight ? _edgeInset : null;
        }

        final isRight = _dragOffset != null
            ? (_dragOffset!.dx + _handleWidth / 2) >= area.width / 2
            : widget.position.snapRight;

        final borderRadius = _expanded
            ? BorderRadius.circular(22)
            : BorderRadius.circular(16);

        final chevronIcon = _expanded
            ? (isRight
                ? Icons.chevron_right_rounded
                : Icons.chevron_left_rounded)
            : (isRight
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded);

        final edgeHandleTapButton = Semantics(
          button: true,
          label: _expanded ? 'Collapse NEXORA handle' : 'Expand NEXORA handle',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleExpanded,
            child: SizedBox(
              width: _handleWidth,
              height: _handleHeight,
              child: Icon(chevronIcon, size: 18, color: fgColor),
            ),
          ),
        );

        final actionButtons = <Widget>[
          _HandleActionButton(
            tooltip: 'Back',
            icon: Icons.arrow_back_rounded,
            color: fgColor,
            onTap: () {
              _autoCollapseTimer?.cancel();
              setState(() => _expanded = false);
              widget.onBack();
            },
          ),
          _HandleActionButton(
            tooltip: 'NEXORA Home',
            icon: Icons.apps_rounded,
            color: fgColor,
            onTap: () {
              _autoCollapseTimer?.cancel();
              setState(() => _expanded = false);
              widget.onMinimizeHome();
            },
          ),
          _HandleActionButton(
            tooltip: 'Options & Appearance',
            icon: Icons.tune_rounded,
            color: fgColor,
            onTap: () {
              _autoCollapseTimer?.cancel();
              setState(() => _expanded = false);
              widget.onOpenMenu();
            },
          ),
          _HandleActionButton(
            tooltip: 'Hide Handle',
            icon: Icons.visibility_off_outlined,
            color: fgColor,
            onTap: () {
              _autoCollapseTimer?.cancel();
              setState(() => _expanded = false);
              widget.onHideHandle();
            },
          ),
        ];

        final contentRow = Row(
          mainAxisSize: MainAxisSize.min,
          children: _expanded
              ? (isRight
                  ? [...actionButtons, edgeHandleTapButton]
                  : [edgeHandleTapButton, ...actionButtons])
              : [edgeHandleTapButton],
        );

        final pillWidget = GestureDetector(
          onPanStart: (details) {
            _autoCollapseTimer?.cancel();
            final startLeft = isRight ? area.width - _handleWidth : 0.0;
            setState(() {
              _expanded = false;
              _dragOffset = Offset(startLeft, top);
            });
          },
          onPanUpdate: (details) {
            if (_dragOffset == null) return;
            setState(() {
              _dragOffset = Offset(
                (_dragOffset!.dx + details.delta.dx)
                    .clamp(0.0, area.width - _handleWidth),
                (_dragOffset!.dy + details.delta.dy)
                    .clamp(12.0, usableH - 12.0),
              );
            });
          },
          onPanEnd: (_) {
            final current = _dragOffset;
            setState(() => _dragOffset = null);
            if (current != null) {
              final next = computeEdgeSnapPosition(
                offset: current,
                areaSize: area,
                handleWidth: _handleWidth,
                handleHeight: _handleHeight,
              );
              widget.onPositionChanged(next);
            }
          },
          child: NexoraShellGlassContainer(
            appearance: widget.appearance,
            useLightweightFallback:
                widget.useLightweightFallback || reduceMotion,
            borderRadius: borderRadius,
            minimalAlpha: _expanded ? 0.80 : 0.45,
            child: contentRow,
          ),
        );

        return Stack(
          children: [
            Positioned(
              top: top,
              left: left,
              right: right,
              child: IgnorePointer(
                ignoring: !widget.visible,
                child: AnimatedOpacity(
                  opacity: targetOpacity,
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: pillWidget,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HandleActionButton extends StatelessWidget {
  const _HandleActionButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
