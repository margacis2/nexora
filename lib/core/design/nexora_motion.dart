import 'package:material_ui/material_ui.dart';

/// Lightweight, jank-free motion helpers respecting platform reduce-motion flags.
class NexoraMotion {
  const NexoraMotion._();

  static const Duration quick = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration emphasized = Duration(milliseconds: 280);
  static const Curve smoothCurve = Curves.easeOutCubic;

  static bool reduceMotionOf(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  /// Shared-axis / fade-through style page transition builder with minimal allocation.
  static PageTransitionsBuilder androidTransition({required bool reduceMotion}) {
    if (reduceMotion) {
      return const _InstantPageTransitionsBuilder();
    }
    return const _FadeThroughPageTransitionsBuilder();
  }
}

class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

class _FadeThroughPageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeThroughPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.03, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Short 200–280 ms staggered entrance wrapper for dashboard tiles and lists.
class NexoraStaggeredEntrance extends StatefulWidget {
  const NexoraStaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<NexoraStaggeredEntrance> createState() =>
      _NexoraStaggeredEntranceState();
}

class _NexoraStaggeredEntranceState extends State<NexoraStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _opacity;
  Animation<Offset>? _slide;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (NexoraMotion.reduceMotionOf(context)) return;

    final delayMs = (widget.index.clamp(0, 8) * 26);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 220 + delayMs),
    );
    final intervalStart = delayMs / (220 + delayMs);
    final curved = CurvedAnimation(
      parent: _controller!,
      curve: Interval(intervalStart, 1.0, curve: Curves.easeOutCubic),
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(curved);
    _controller!.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || _opacity == null || _slide == null) {
      return widget.child;
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity!,
        child: SlideTransition(
          position: _slide!,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Tactile pressed-state scale feedback (0.97x) that degrades gracefully when
/// reduce-motion is enabled.
class NexoraPressableScale extends StatefulWidget {
  const NexoraPressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;

  @override
  State<NexoraPressableScale> createState() => _NexoraPressableScaleState();
}

class _NexoraPressableScaleState extends State<NexoraPressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = NexoraMotion.reduceMotionOf(context);
    return RepaintBoundary(
      child: AnimatedScale(
        scale: (!reduce && _pressed) ? 0.97 : 1.0,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          clipBehavior: widget.borderRadius != null ? Clip.antiAlias : Clip.none,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onHighlightChanged: (v) {
              if (_pressed != v) setState(() => _pressed = v);
            },
            borderRadius: widget.borderRadius,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Cheap RepaintBoundary-isolated shimmer skeleton box replacing heavy spinners.
class NexoraShimmerBox extends StatefulWidget {
  const NexoraShimmerBox({
    super.key,
    this.height = 72,
    this.width = double.infinity,
    this.radius = 20,
  });

  final double height;
  final double width;
  final double radius;

  @override
  State<NexoraShimmerBox> createState() => _NexoraShimmerBoxState();
}

class _NexoraShimmerBoxState extends State<NexoraShimmerBox>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = NexoraMotion.reduceMotionOf(context);
    if (reduce) {
      _controller?.dispose();
      _controller = null;
      return;
    }
    _controller ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surfaceContainer;
    final highlight = scheme.surfaceContainerHigh;

    if (_controller == null) {
      return Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      );
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: SizedBox(
          height: widget.height,
          width: widget.width,
          child: AnimatedBuilder(
            animation: _controller!,
            builder: (context, _) {
              final t = _controller!.value * 2 - 0.5;
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(t - 0.8, -0.2),
                    end: Alignment(t + 0.8, 0.2),
                    colors: [base, highlight, base],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
