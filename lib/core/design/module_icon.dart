import 'package:material_ui/material_ui.dart';

import '../modules/module_registry.dart';
import 'nexora_colors.dart';
import 'nexora_svg_icon.dart';

/// Unified module icon loader rendering bundled geometric SVG vector logos from
/// `assets/branding/modules/<module>.svg` with per-module accent colors & optional Hero.
class ModuleIcon extends StatelessWidget {
  const ModuleIcon({
    super.key,
    required this.moduleId,
    this.size = 42,
    this.showBadgeContainer = true,
    this.heroTag,
    this.iconColor,
  });

  final String moduleId;
  final double size;
  final bool showBadgeContainer;
  final String? heroTag;
  final Color? iconColor;

  static String canonicalId(String raw) {
    return switch (raw) {
      'store' || 'widgets' => 'miniapp_store',
      'swap' => 'converter',
      'pdf' => 'pdf_tools',
      'image' => 'image_editor',
      'calc' => 'calculator',
      'files' => 'file_manager',
      'media' => 'media_center',
      'docs' => 'documents',
      'chat' => 'communication',
      'ai' => 'ai_center',
      'map' => 'maps',
      _ => raw,
    };
  }

  static String assetPathFor(String raw) =>
      'assets/branding/modules/${canonicalId(raw)}.svg';

  @override
  Widget build(BuildContext context) {
    final canonical = canonicalId(moduleId);
    final palette = ModuleTheme.of(context).paletteFor(canonical);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glyphSize = showBadgeContainer ? size * 0.52 : size;
    final glyph = NexoraSvgIcon.asset(
      assetPathFor(canonical),
      size: glyphSize,
      color: iconColor ?? palette.accent,
      fallbackIcon: ModuleRegistry.iconForKey(canonical),
    );

    final widget = showBadgeContainer
        ? Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.accent.withValues(alpha: isDark ? 0.22 : 0.14),
                  palette.secondary.withValues(alpha: isDark ? 0.10 : 0.06),
                ],
              ),
              borderRadius: BorderRadius.circular(size * 0.32),
              border: Border.all(
                color: palette.accent.withValues(alpha: isDark ? 0.34 : 0.22),
                width: 1,
              ),
            ),
            child: glyph,
          )
        : glyph;

    if (heroTag == null || heroTag!.isEmpty) return widget;
    return Hero(
      tag: heroTag!,
      child: Material(
        type: MaterialType.transparency,
        child: widget,
      ),
    );
  }
}
