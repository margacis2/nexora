import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';

/// Constrains page body width on large tablets/landscape while maintaining
/// responsive horizontal gutters on narrow (320px+) Android phones.
class ResponsivePageContainer extends StatelessWidget {
  const ResponsivePageContainer({
    super.key,
    required this.child,
    this.maxWidth = NexoraShapes.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width >= 900
        ? NexoraShapes.spaceXl
        : width >= NexoraShapes.tabletBreakpoint
            ? NexoraShapes.spaceLg
            : NexoraShapes.spaceMd;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: child,
        ),
      ),
    );
  }
}

/// Branded scaffold with optional per-module gradient header, accent theme
/// scoping (`ThemeExtension<ModuleTheme>`), and consistent surface geometry.
class NexoraModuleScope extends StatelessWidget {
  const NexoraModuleScope({
    super.key,
    required this.moduleId,
    required this.child,
  });

  final String moduleId;
  final Widget child;

  static ThemeData themedFor(BuildContext context, String moduleId) {
    final baseTheme = Theme.of(context);
    final palette = ModuleTheme.of(context).paletteFor(moduleId);
    final isDark = baseTheme.brightness == Brightness.dark;
    return baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: palette.accent,
        onPrimary: palette.onAccent,
        primaryContainer: palette.containerTint,
        secondary: palette.secondary,
      ),
      appBarTheme: baseTheme.appBarTheme.copyWith(
        backgroundColor: Color.alphaBlend(
          palette.accent.withValues(alpha: isDark ? 0.14 : 0.08),
          baseTheme.scaffoldBackgroundColor,
        ),
        surfaceTintColor: palette.accent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.accent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: themedFor(context, moduleId),
      child: child,
    );
  }
}

class NexoraScaffold extends StatelessWidget {
  const NexoraScaffold({
    super.key,
    required this.title,
    required this.body,
    this.moduleId,
    this.subtitle,
    this.actions,
    this.leading,
    this.floatingActionButton,
    this.bottom,
    this.bottomNavigationBar,
    this.showModuleIcon = true,
  });

  final String title;
  final Widget body;
  final String? moduleId;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? leading;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;
  final Widget? bottomNavigationBar;
  final bool showModuleIcon;

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final palette = moduleId != null
        ? ModuleTheme.of(context).paletteFor(moduleId!)
        : null;

    final effectiveTheme = moduleId != null
        ? NexoraModuleScope.themedFor(context, moduleId!)
        : baseTheme;

    return Theme(
      data: effectiveTheme,
      child: Scaffold(
        appBar: AppBar(
          leading: leading,
          titleSpacing: leading == null ? 16 : 0,
          flexibleSpace: palette == null
              ? null
              : DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: NexoraGradients.moduleHeaderTint(
                      palette,
                      effectiveTheme.brightness,
                    ),
                  ),
                ),
          title: Row(
            children: [
              if (moduleId != null && showModuleIcon) ...[
                ModuleIcon(
                  moduleId: moduleId!,
                  size: 32,
                  heroTag: 'home-module-${ModuleIcon.canonicalId(moduleId!)}',
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: effectiveTheme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          actions: actions,
          bottom: bottom,
        ),
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }
}

/// Elevated or dark-hairline card (22 dp radius) honoring light tonal depth.
class NexoraCard extends StatelessWidget {
  const NexoraCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(NexoraShapes.spaceMd),
    this.onTap,
    this.accentColor,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? accentColor;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final radius = borderRadius ?? NexoraShapes.cardRadius;
    final borderColor = accentColor != null
        ? accentColor!.withValues(alpha: isDark ? 0.42 : 0.28)
        : theme.colorScheme.outlineVariant;

    final inner = Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: 1),
        boxShadow: isDark ? null : NexoraShapes.softShadow(theme.brightness),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );

    if (onTap == null) return inner;
    return NexoraPressableScale(
      borderRadius: radius,
      onTap: onTap,
      child: inner,
    );
  }
}

/// Interactive tile with press scale, rounded geometry, leading artwork, and label.
class NexoraTile extends StatelessWidget {
  const NexoraTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = accentColor != null
        ? accentColor!.withValues(alpha: isDark ? 0.35 : 0.22)
        : theme.colorScheme.outlineVariant;

    return NexoraPressableScale(
      borderRadius: NexoraShapes.tileRadius,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: NexoraShapes.tileRadius,
          border: Border.all(color: borderColor, width: 1),
          boxShadow: isDark ? null : NexoraShapes.softShadow(theme.brightness),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Rounded filter/tag pill chip aligned to NEXORA's design grammar.
class NexoraChip extends StatelessWidget {
  const NexoraChip({
    super.key,
    required this.label,
    this.selected = false,
    this.icon,
    this.accentColor,
    this.onSelected,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final Color? accentColor;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = accentColor ?? theme.colorScheme.primary;
    final bg = selected
        ? accent.withValues(alpha: theme.brightness == Brightness.dark ? 0.22 : 0.14)
        : theme.colorScheme.surfaceContainer;
    final border = selected ? accent : theme.colorScheme.outlineVariant;
    final fg = selected ? accent : theme.colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onSelected,
      borderRadius: NexoraShapes.chipRadius,
      child: AnimatedContainer(
        duration: NexoraMotion.quick,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: NexoraShapes.chipRadius,
          border: Border.all(color: border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Consistent section header with optional trailing action button.
class NexoraSectionHeader extends StatelessWidget {
  const NexoraSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

/// Modal bottom sheet container with subtle glass backdrop blur strictly on sheets.
class NexoraSheet extends StatelessWidget {
  const NexoraSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: NexoraShapes.sheetRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: isDark ? 0.92 : 0.96),
            borderRadius: NexoraShapes.sheetRadius,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(NexoraShapes.radiusPill),
                ),
              ),
              if (title != null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title!, style: theme.textTheme.titleLarge),
                            if (subtitle != null)
                              Text(subtitle!, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showNexoraSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: builder,
  );
}

/// Compact badge conveying status with both icon/symbol and label text.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded-square avatar for Mini-Apps rendering their bundled 512x512 logo or
/// falling back cleanly to a deterministic gradient + bold initial letter.
class NexoraMiniAppAvatar extends StatelessWidget {
  const NexoraMiniAppAvatar({
    super.key,
    required this.appId,
    required this.name,
    this.iconPath,
    this.size = 44,
    this.enabled = true,
  });

  final String appId;
  final String name;
  final String? iconPath;
  final double size;
  final bool enabled;

  static final List<List<Color>> _fallbackPairs = [
    const [NexoraColors.primaryIndigo, NexoraColors.primaryViolet],
    const [Color(0xFF0891B2), NexoraColors.accentCyan],
    const [Color(0xFFDB2777), NexoraColors.accentCoral],
    const [Color(0xFF059669), Color(0xFF14B8A6)],
    const [Color(0xFFEA580C), Color(0xFFF59E0B)],
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(size * 0.30);
    final hasFile = iconPath != null &&
        iconPath!.trim().isNotEmpty &&
        File(iconPath!).existsSync();

    final hash = appId.codeUnits.fold<int>(0, (acc, c) => acc + c * 31);
    final pair = _fallbackPairs[hash.abs() % _fallbackPairs.length];
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? 'N' : trimmed.substring(0, 1).toUpperCase();

    final content = hasFile
        ? Image.file(
            File(iconPath!),
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: 128,
            cacheHeight: 128,
            errorBuilder: (_, _, _) => _GradientInitial(
              initial: initial,
              colors: pair,
              size: size,
            ),
          )
        : _GradientInitial(
            initial: initial,
            colors: pair,
            size: size,
          );

    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: theme.colorScheme.outlineVariant,
            width: 1,
          ),
        ),
        child: content,
      ),
    );
  }
}

class _GradientInitial extends StatelessWidget {
  const _GradientInitial({
    required this.initial,
    required this.colors,
    required this.size,
  });

  final String initial;
  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.44,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

/// CustomPainter-illustrated empty state card (zero raster images needed).
class NexoraEmptyState extends StatelessWidget {
  const NexoraEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.accentColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = accentColor ?? theme.colorScheme.primary;
    return NexoraCard(
      padding: const EdgeInsets.all(NexoraShapes.spaceLg),
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 96,
                  height: 76,
                  child: CustomPaint(
                    painter: _OrbitalIllustrationPainter(
                      primary: accent,
                      secondary: theme.colorScheme.secondary,
                      surface: theme.colorScheme.surfaceContainer,
                    ),
                    child: Center(
                      child: Icon(icon, size: 30, color: accent),
                    ),
                  ),
                ),
                const SizedBox(height: NexoraShapes.spaceMd),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: NexoraShapes.spaceXs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: NexoraShapes.spaceMd),
                  FilledButton.tonal(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitalIllustrationPainter extends CustomPainter {
  const _OrbitalIllustrationPainter({
    required this.primary,
    required this.secondary,
    required this.surface,
  });

  final Color primary;
  final Color secondary;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      26,
      Paint()..color = primary.withValues(alpha: 0.14),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.28);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 82, height: 34),
      Paint()
        ..color = primary.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final angle = -math.pi * 0.18;
    canvas.drawCircle(
      Offset(41 * math.cos(angle), 17 * math.sin(angle)),
      4.0,
      Paint()..color = secondary,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbitalIllustrationPainter old) =>
      old.primary != primary || old.secondary != secondary;
}

/// Shimmer loading skeleton replacing plain static boxes and spinners.
class NexoraSkeletonBox extends StatelessWidget {
  const NexoraSkeletonBox({
    super.key,
    this.height = 72,
    this.width = double.infinity,
    this.radius = NexoraShapes.radiusMd,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return NexoraShimmerBox(height: height, width: width, radius: radius);
  }
}
