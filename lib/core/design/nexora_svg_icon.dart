import 'dart:collection';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Parsed geometric instruction ready to paint on a [Canvas].
class SvgCommand {
  const SvgCommand({
    required this.path,
    required this.fill,
    required this.stroke,
    required this.strokeWidth,
    required this.strokeCap,
    required this.strokeJoin,
    required this.opacity,
  });

  final Path path;
  final bool fill;
  final bool stroke;
  final double strokeWidth;
  final StrokeCap strokeCap;
  final StrokeJoin strokeJoin;
  final double opacity;
}

class ParsedSvg {
  const ParsedSvg({
    required this.viewBox,
    required this.commands,
  });

  final Rect viewBox;
  final List<SvgCommand> commands;
}

/// Tiny pure-Dart SVG icon renderer (< 200 LOC, zero runtime dependencies)
/// supporting `<path>`, `<rect>`, `<circle>`, `<line>`, `viewBox`, fills,
/// strokes, opacity, and in-memory parse caching.
class NexoraSvgIcon extends StatefulWidget {
  const NexoraSvgIcon.asset(
    this.assetPath, {
    super.key,
    this.size = 24,
    this.color,
    this.fallbackIcon,
  });

  final String assetPath;
  final double size;
  final Color? color;
  final IconData? fallbackIcon;

  static final LinkedHashMap<String, ParsedSvg> _cache =
      LinkedHashMap<String, ParsedSvg>();

  /// Clears cached SVG geometry (useful in tests).
  static void clearCache() => _cache.clear();

  /// Synchronously parses an SVG XML snippet into cached vector commands.
  static ParsedSvg parseXml(String xml) {
    var viewBox = const Rect.fromLTWH(0, 0, 24, 24);
    final svgTag = RegExp(r'<svg\b([^>]*)>', caseSensitive: false).firstMatch(xml);
    if (svgTag != null) {
      final vb = _attr(svgTag.group(1)!, 'viewBox');
      if (vb != null) {
        final nums = _parseNums(vb);
        if (nums.length == 4 && nums[2] > 0 && nums[3] > 0) {
          viewBox = Rect.fromLTWH(nums[0], nums[1], nums[2], nums[3]);
        }
      }
    }

    final commands = <SvgCommand>[];
    final tagRegex = RegExp(
      r'<(path|rect|circle|line|polyline|polygon)\b([^>]*)/?>',
      caseSensitive: false,
    );
    for (final m in tagRegex.allMatches(xml)) {
      final tag = m.group(1)!.toLowerCase();
      final attrs = m.group(2)!;
      final path = switch (tag) {
        'path' => _parsePathData(_attr(attrs, 'd') ?? ''),
        'rect' => _parseRect(attrs),
        'circle' => _parseCircle(attrs),
        'line' => _parseLine(attrs),
        'polyline' => _parsePoly(attrs, closed: false),
        'polygon' => _parsePoly(attrs, closed: true),
        _ => Path(),
      };
      final fillAttr = _attr(attrs, 'fill');
      final strokeAttr = _attr(attrs, 'stroke');
      final fill = fillAttr != null && fillAttr.toLowerCase() != 'none';
      final stroke = strokeAttr != null && strokeAttr.toLowerCase() != 'none';
      final sw = double.tryParse(_attr(attrs, 'stroke-width') ?? '') ?? 1.8;
      final op =
          (double.tryParse(_attr(attrs, 'opacity') ?? '') ?? 1.0).clamp(0.0, 1.0);
      final cap = switch (_attr(attrs, 'stroke-linecap')) {
        'round' => StrokeCap.round,
        'square' => StrokeCap.square,
        _ => StrokeCap.butt,
      };
      final join = switch (_attr(attrs, 'stroke-linejoin')) {
        'round' => StrokeJoin.round,
        'bevel' => StrokeJoin.bevel,
        _ => StrokeJoin.miter,
      };
      commands.add(
        SvgCommand(
          path: path,
          fill: fill || (!fill && !stroke && tag != 'line'),
          stroke: stroke,
          strokeWidth: sw,
          strokeCap: cap,
          strokeJoin: join,
          opacity: op,
        ),
      );
    }

    return ParsedSvg(viewBox: viewBox, commands: commands);
  }

  static String? _attr(String attrs, String name) {
    final m = RegExp(
      '\\b$name\\s*=\\s*"([^"]*)"|\\b$name\\s*=\\s*\'([^\']*)\'',
      caseSensitive: false,
    ).firstMatch(attrs);
    return m?.group(1) ?? m?.group(2);
  }

  static List<double> _parseNums(String input) {
    final matches =
        RegExp(r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?').allMatches(input);
    return [for (final m in matches) double.parse(m.group(0)!)];
  }

  static Path _parseRect(String attrs) {
    final x = double.tryParse(_attr(attrs, 'x') ?? '') ?? 0;
    final y = double.tryParse(_attr(attrs, 'y') ?? '') ?? 0;
    final w = double.tryParse(_attr(attrs, 'width') ?? '') ?? 0;
    final h = double.tryParse(_attr(attrs, 'height') ?? '') ?? 0;
    final rx = double.tryParse(_attr(attrs, 'rx') ?? '') ?? 0;
    final p = Path();
    if (rx > 0) {
      p.addRRect(RRect.fromRectXY(Rect.fromLTWH(x, y, w, h), rx, rx));
    } else {
      p.addRect(Rect.fromLTWH(x, y, w, h));
    }
    return p;
  }

  static Path _parseCircle(String attrs) {
    final cx = double.tryParse(_attr(attrs, 'cx') ?? '') ?? 0;
    final cy = double.tryParse(_attr(attrs, 'cy') ?? '') ?? 0;
    final r = double.tryParse(_attr(attrs, 'r') ?? '') ?? 0;
    return Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
  }

  static Path _parseLine(String attrs) {
    final x1 = double.tryParse(_attr(attrs, 'x1') ?? '') ?? 0;
    final y1 = double.tryParse(_attr(attrs, 'y1') ?? '') ?? 0;
    final x2 = double.tryParse(_attr(attrs, 'x2') ?? '') ?? 0;
    final y2 = double.tryParse(_attr(attrs, 'y2') ?? '') ?? 0;
    return Path()
      ..moveTo(x1, y1)
      ..lineTo(x2, y2);
  }

  static Path _parsePoly(String attrs, {required bool closed}) {
    final nums = _parseNums(_attr(attrs, 'points') ?? '');
    final p = Path();
    if (nums.length >= 2) {
      p.moveTo(nums[0], nums[1]);
      for (var i = 2; i + 1 < nums.length; i += 2) {
        p.lineTo(nums[i], nums[i + 1]);
      }
      if (closed) p.close();
    }
    return p;
  }

  static Path _parsePathData(String d) {
    final p = Path();
    final tokens = RegExp(
      r'[MmLlHhVvCcQqZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
    ).allMatches(d).map((m) => m.group(0)!).toList();

    var idx = 0;
    var cmd = '';
    var cx = 0.0;
    var cy = 0.0;
    var sx = 0.0;
    var sy = 0.0;

    bool isCmd(String s) =>
        s.length == 1 && 'MmLlHhVvCcQqZz'.contains(s);
    double nextNum() => double.parse(tokens[idx++]);

    while (idx < tokens.length) {
      if (isCmd(tokens[idx])) {
        cmd = tokens[idx++];
      }
      switch (cmd) {
        case 'M':
          cx = nextNum();
          cy = nextNum();
          sx = cx;
          sy = cy;
          p.moveTo(cx, cy);
          cmd = 'L';
        case 'm':
          cx += nextNum();
          cy += nextNum();
          sx = cx;
          sy = cy;
          p.moveTo(cx, cy);
          cmd = 'l';
        case 'L':
          cx = nextNum();
          cy = nextNum();
          p.lineTo(cx, cy);
        case 'l':
          cx += nextNum();
          cy += nextNum();
          p.lineTo(cx, cy);
        case 'H':
          cx = nextNum();
          p.lineTo(cx, cy);
        case 'h':
          cx += nextNum();
          p.lineTo(cx, cy);
        case 'V':
          cy = nextNum();
          p.lineTo(cx, cy);
        case 'v':
          cy += nextNum();
          p.lineTo(cx, cy);
        case 'C':
          final x1 = nextNum(), y1 = nextNum();
          final x2 = nextNum(), y2 = nextNum();
          cx = nextNum();
          cy = nextNum();
          p.cubicTo(x1, y1, x2, y2, cx, cy);
        case 'c':
          final x1 = cx + nextNum(), y1 = cy + nextNum();
          final x2 = cx + nextNum(), y2 = cy + nextNum();
          cx += nextNum();
          cy += nextNum();
          p.cubicTo(x1, y1, x2, y2, cx, cy);
        case 'Q':
          final qx = nextNum(), qy = nextNum();
          cx = nextNum();
          cy = nextNum();
          p.quadraticBezierTo(qx, qy, cx, cy);
        case 'q':
          final qx = cx + nextNum(), qy = cy + nextNum();
          cx += nextNum();
          cy += nextNum();
          p.quadraticBezierTo(qx, qy, cx, cy);
        case 'Z':
        case 'z':
          p.close();
          cx = sx;
          cy = sy;
        default:
          idx++;
      }
    }
    return p;
  }

  @override
  State<NexoraSvgIcon> createState() => _NexoraSvgIconState();
}

class _NexoraSvgIconState extends State<NexoraSvgIcon> {
  ParsedSvg? _parsed;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(NexoraSvgIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath) {
      _load();
    }
  }

  Future<void> _load() async {
    final cached = NexoraSvgIcon._cache[widget.assetPath];
    if (cached != null) {
      setState(() {
        _parsed = cached;
        _failed = false;
      });
      return;
    }
    try {
      final raw = await rootBundle.loadString(widget.assetPath);
      final parsed = NexoraSvgIcon.parseXml(raw);
      NexoraSvgIcon._cache[widget.assetPath] = parsed;
      if (mounted) {
        setState(() {
          _parsed = parsed;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedColor = widget.color ?? IconTheme.of(context).color ?? Colors.white;
    final parsed = _parsed;
    if (_failed || parsed == null) {
      return Icon(
        widget.fallbackIcon ?? Icons.widgets_outlined,
        size: widget.size,
        color: resolvedColor,
      );
    }
    return CustomPaint(
      size: Size.square(widget.size),
      painter: _SvgPainter(parsed: parsed, color: resolvedColor),
    );
  }
}

class _SvgPainter extends CustomPainter {
  const _SvgPainter({required this.parsed, required this.color});

  final ParsedSvg parsed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final vb = parsed.viewBox;
    final scale = math.min(size.width / vb.width, size.height / vb.height);
    final dx = (size.width - vb.width * scale) / 2 - vb.left * scale;
    final dy = (size.height - vb.height * scale) / 2 - vb.top * scale;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);
    for (final cmd in parsed.commands) {
      final col = color.withValues(alpha: color.a * cmd.opacity);
      if (cmd.fill) {
        canvas.drawPath(
          cmd.path,
          Paint()
            ..color = col
            ..style = PaintingStyle.fill
            ..isAntiAlias = true,
        );
      }
      if (cmd.stroke) {
        canvas.drawPath(
          cmd.path,
          Paint()
            ..color = col
            ..style = PaintingStyle.stroke
            ..strokeWidth = cmd.strokeWidth
            ..strokeCap = cmd.strokeCap
            ..strokeJoin = cmd.strokeJoin
            ..isAntiAlias = true,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SvgPainter old) =>
      old.parsed != parsed || old.color != color;
}
