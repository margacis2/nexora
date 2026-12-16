import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Optional native shell appearance modes around mini-apps.
///
/// Strictly applies ONLY to small native shell surfaces (pill, toolbar, sheets)
/// and NEVER places a blur overlay across the messaging WebView itself.
enum MiniAppShellAppearance {
  original('Minimal Transparent', 'Minimal semi-transparent handle with zero decoration'),
  material('Nexora Material', 'NEXORA Material 3 tonal native surfaces'),
  liquidGlass('Liquid Glass', 'Optional translucent glass on controls & sheets only');

  const MiniAppShellAppearance(this.label, this.subtitle);
  final String label;
  final String subtitle;

  static MiniAppShellAppearance parse(String? raw) {
    return switch ((raw ?? '').trim()) {
      'liquidGlass' => MiniAppShellAppearance.liquidGlass,
      'material' => MiniAppShellAppearance.material,
      _ => MiniAppShellAppearance.original,
    };
  }
}

/// Resource management profiles for mini-app WebView sessions.
enum MiniAppPerformanceMode {
  batterySaver('Battery Saver', 'Minimize animations & background session retention'),
  balanced('Balanced', 'Standard WebView responsiveness & LRU session pool'),
  performance('Performance', 'Retain active sessions & prioritize UI responsiveness');

  const MiniAppPerformanceMode(this.label, this.subtitle);
  final String label;
  final String subtitle;

  static MiniAppPerformanceMode parse(String? raw) {
    return switch ((raw ?? '').trim()) {
      'batterySaver' => MiniAppPerformanceMode.batterySaver,
      'performance' => MiniAppPerformanceMode.performance,
      _ => MiniAppPerformanceMode.balanced,
    };
  }
}

/// Lightweight translucent surface for native shell pills, toolbars, and sheets.
///
/// Uses bounded `BackdropFilter` ONLY when [appearance] is `liquidGlass` AND
/// [useLightweightFallback] is false (automatically falling back to zero-blur
/// translucent tint + hairline specular border on Reduce Motion, low RAM, or Battery Saver).
class NexoraShellGlassContainer extends StatelessWidget {
  const NexoraShellGlassContainer({
    super.key,
    required this.appearance,
    required this.useLightweightFallback,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.padding = EdgeInsets.zero,
    this.minimalAlpha = 0.62,
  });

  final MiniAppShellAppearance appearance;
  final bool useLightweightFallback;
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final double minimalAlpha;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (appearance == MiniAppShellAppearance.original) {
      return Material(
        color: Colors.black.withValues(alpha: minimalAlpha),
        borderRadius: borderRadius,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      );
    }

    if (appearance == MiniAppShellAppearance.material) {
      return Material(
        color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.94),
        elevation: 3,
        borderRadius: borderRadius,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: child,
        ),
      );
    }

    // Liquid Glass mode (bounded surface ONLY + automatic lightweight fallback)
    final surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  Colors.white.withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.08),
                ]
              : [
                  Colors.white.withValues(alpha: 0.82),
                  Colors.white.withValues(alpha: 0.64),
                ],
        ),
        border: Border.all(
          width: 1,
          color: isDark
              ? Colors.white.withValues(alpha: 0.28)
              : Colors.white.withValues(alpha: 0.72),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (useLightweightFallback) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Material(color: Colors.transparent, child: surface),
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(color: Colors.transparent, child: surface),
      ),
    );
  }
}

/// Extracts a safe local filename from `Content-Disposition` headers or download URL.
String extractDownloadFileName({
  required String url,
  String? contentDisposition,
  String? mimetype,
}) {
  if (contentDisposition != null && contentDisposition.isNotEmpty) {
    final utf8Match = RegExp(
      r"""filename\*\s*=\s*(?:UTF-8|utf-8)''([^;\s]+)""",
    ).firstMatch(contentDisposition);
    if (utf8Match != null && utf8Match.group(1) != null) {
      final decoded = Uri.decodeComponent(utf8Match.group(1)!);
      final safe = _sanitizeFileName(decoded);
      if (safe.isNotEmpty) return safe;
    }
    final plainMatch = RegExp(
      r'''filename\s*=\s*"?([^";\r\n]+)"?''',
      caseSensitive: false,
    ).firstMatch(contentDisposition);
    if (plainMatch != null && plainMatch.group(1) != null) {
      final safe = _sanitizeFileName(plainMatch.group(1)!);
      if (safe.isNotEmpty) return safe;
    }
  }

  final uri = Uri.tryParse(url.startsWith('blob:') ? url.substring(5) : url);
  if (uri != null && uri.pathSegments.isNotEmpty && !url.startsWith('blob:')) {
    final last = uri.pathSegments.last.trim();
    if (last.isNotEmpty) {
      return _sanitizeFileName(last);
    }
  }

  final ext = _extForMime(mimetype);
  return 'nexora_download_${DateTime.now().millisecondsSinceEpoch}$ext';
}

String _sanitizeFileName(String raw) =>
    raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

String _extForMime(String? mime) {
  final m = (mime ?? '').toLowerCase().split(';').first.trim();
  return switch (m) {
    'image/jpeg' => '.jpg',
    'image/png' => '.png',
    'image/webp' => '.webp',
    'image/gif' => '.gif',
    'video/mp4' => '.mp4',
    'video/webm' => '.webm',
    'audio/ogg' => '.ogg',
    'audio/mpeg' => '.mp3',
    'application/pdf' => '.pdf',
    'application/zip' => '.zip',
    _ => '.bin',
  };
}
