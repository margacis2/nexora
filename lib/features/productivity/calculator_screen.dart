import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/nexora_theme.dart';
import '../../core/recents/app_recents_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Recursive-descent arithmetic & scientific expression evaluator (zero eval).
class CalculatorEngine {
  const CalculatorEngine._();

  static double evaluate(String input) {
    final parser = _Parser(input.replaceAll('π', 'pi').replaceAll('×', '*').replaceAll('÷', '/'));
    final value = parser.parseExpression();
    parser.expectEnd();
    if (!value.isFinite) {
      throw const FormatException('Undefined result');
    }
    return value;
  }
}

class _Parser {
  _Parser(this.source);
  final String source;
  int pos = 0;

  void _skipWs() {
    while (pos < source.length && source[pos].trim().isEmpty) {
      pos++;
    }
  }

  void expectEnd() {
    _skipWs();
    if (pos < source.length) {
      throw FormatException('Unexpected token at position $pos');
    }
  }

  double parseExpression() {
    var left = parseTerm();
    while (true) {
      _skipWs();
      if (pos < source.length && (source[pos] == '+' || source[pos] == '-')) {
        final op = source[pos++];
        final right = parseTerm();
        left = op == '+' ? left + right : left - right;
      } else {
        break;
      }
    }
    return left;
  }

  double parseTerm() {
    var left = parsePower();
    while (true) {
      _skipWs();
      if (pos < source.length &&
          (source[pos] == '*' || source[pos] == '/' || source[pos] == '%')) {
        final op = source[pos++];
        final right = parsePower();
        if (op == '*') {
          left *= right;
        } else if (op == '/') {
          if (right == 0) throw const FormatException('Division by zero');
          left /= right;
        } else {
          left %= right;
        }
      } else {
        break;
      }
    }
    return left;
  }

  double parsePower() {
    var base = parseUnary();
    _skipWs();
    if (pos < source.length && source[pos] == '^') {
      pos++;
      final exp = parsePower();
      base = math.pow(base, exp).toDouble();
    }
    return base;
  }

  double parseUnary() {
    _skipWs();
    if (pos < source.length && source[pos] == '-') {
      pos++;
      return -parseUnary();
    }
    if (pos < source.length && source[pos] == '+') {
      pos++;
      return parseUnary();
    }
    return parsePrimary();
  }

  double parsePrimary() {
    _skipWs();
    if (pos >= source.length) {
      throw const FormatException('Unexpected end of expression');
    }
    if (source[pos] == '(') {
      pos++;
      final val = parseExpression();
      _skipWs();
      if (pos >= source.length || source[pos] != ')') {
        throw const FormatException('Missing closing parenthesis');
      }
      pos++;
      return val;
    }

    final start = pos;
    if (_isAlpha(source[pos])) {
      while (pos < source.length && _isAlpha(source[pos])) {
        pos++;
      }
      final name = source.substring(start, pos).toLowerCase();
      if (name == 'pi') return math.pi;
      if (name == 'e') return math.e;
      _skipWs();
      if (pos >= source.length || source[pos] != '(') {
        throw FormatException('Unknown symbol "$name"');
      }
      pos++;
      final arg = parseExpression();
      _skipWs();
      if (pos >= source.length || source[pos] != ')') {
        throw const FormatException('Missing closing parenthesis');
      }
      pos++;
      return switch (name) {
        'sqrt' => math.sqrt(arg),
        'sin' => math.sin(arg * math.pi / 180.0),
        'cos' => math.cos(arg * math.pi / 180.0),
        'tan' => math.tan(arg * math.pi / 180.0),
        'ln' => math.log(arg),
        'log' => math.log(arg) / math.ln10,
        'abs' => arg.abs(),
        _ => throw FormatException('Unsupported function "$name"'),
      };
    }

    while (pos < source.length &&
        (source.codeUnitAt(pos) >= 48 && source.codeUnitAt(pos) <= 57 ||
            source[pos] == '.')) {
      pos++;
    }
    if (start == pos) {
      throw FormatException('Invalid character "${source[pos]}"');
    }
    return double.parse(source.substring(start, pos));
  }

  bool _isAlpha(String ch) {
    final c = ch.toLowerCase().codeUnitAt(0);
    return c >= 97 && c <= 122;
  }
}

/// Offline scientific calculator with expression editing, token backspace,
/// distinct symbol/function color tokens, and local history.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();

  /// Removes either a trailing function token (e.g. `sin(`) or a single char.
  static String backspaceExpression(String current) {
    if (current.isEmpty) return '';
    const tokens = [
      'sqrt(',
      'sin(',
      'cos(',
      'tan(',
      'abs(',
      'log(',
      'ln(',
    ];
    for (final tok in tokens) {
      if (current.endsWith(tok)) {
        return current.substring(0, current.length - tok.length);
      }
    }
    return current.substring(0, current.length - 1);
  }
}

enum _CalcKeyCategory { digit, symbol, function, clear, backspace, equals }

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expr = '';
  String _result = '0';
  final List<String> _history = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final saved = AppRecentsService.maybeOf(context)?.getSavedState('calculator');
      if (saved != null && _expr.isEmpty) {
        final sExpr = (saved['expr'] as String?) ?? '';
        final sRes = (saved['result'] as String?) ?? '0';
        final sHist = (saved['history'] as List<dynamic>?)
                ?.whereType<String>()
                .toList() ??
            const <String>[];
        if (sExpr.isNotEmpty || sHist.isNotEmpty) {
          setState(() {
            _expr = sExpr;
            _result = sRes;
            _history
              ..clear()
              ..addAll(sHist);
          });
        }
      }
    });
  }

  void _syncRecentsState() {
    final svc = AppRecentsService.maybeOf(context);
    if (svc == null) return;
    final summary = _expr.isNotEmpty
        ? '$_expr = $_result'
        : (_history.isNotEmpty ? _history.first : null);
    svc.updateTaskContext(
      'calculator',
      subtitle: summary,
      extraState: {
        'expr': _expr,
        'result': _result,
        'history': _history.take(10).toList(),
      },
    );
  }

  static const _sciRows = <List<String>>[
    ['sin(', 'cos(', 'tan(', 'sqrt(', 'π'],
    ['(', ')', '^', 'ln(', 'log('],
  ];

  static const _mainRows = <List<String>>[
    ['AC', '⌫', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '-'],
    ['1', '2', '3', '+'],
    ['0', '00', '.', '='],
  ];

  void _append(String token) {
    setState(() => _expr += token);
    _syncRecentsState();
  }

  void _backspace() {
    if (_expr.isEmpty) return;
    setState(() {
      _expr = CalculatorScreen.backspaceExpression(_expr);
      if (_expr.isEmpty) {
        _result = '0';
      }
    });
    _syncRecentsState();
  }

  void _clearAll() {
    setState(() {
      _expr = '';
      _result = '0';
    });
    _syncRecentsState();
  }

  void _evaluate() {
    if (_expr.trim().isEmpty) return;
    try {
      final val = CalculatorEngine.evaluate(_expr);
      final formatted = val
          .toStringAsFixed(10)
          .replaceFirst(RegExp(r'\.?0+$'), '');
      setState(() {
        _result = formatted;
        _history.insert(0, '$_expr = $formatted');
      });
      _syncRecentsState();
    } catch (_) {
      setState(() => _result = 'Error');
    }
  }

  _CalcKeyCategory _categoryFor(String key) {
    switch (key) {
      case '=':
        return _CalcKeyCategory.equals;
      case 'AC':
        return _CalcKeyCategory.clear;
      case '⌫':
        return _CalcKeyCategory.backspace;
      case '÷':
      case '×':
      case '-':
      case '+':
      case '%':
      case '(':
      case ')':
      case '^':
        return _CalcKeyCategory.symbol;
      case 'sin(':
      case 'cos(':
      case 'tan(':
      case 'sqrt(':
      case 'ln(':
      case 'log(':
      case 'π':
      case 'e':
        return _CalcKeyCategory.function;
      default:
        return _CalcKeyCategory.digit;
    }
  }

  ({Color bg, Color fg}) _colorsFor(ColorScheme cs, _CalcKeyCategory cat) {
    return switch (cat) {
      _CalcKeyCategory.equals => (bg: cs.primary, fg: cs.onPrimary),
      _CalcKeyCategory.clear => (bg: cs.errorContainer, fg: cs.onErrorContainer),
      _CalcKeyCategory.backspace => (
          bg: cs.tertiaryContainer,
          fg: cs.onTertiaryContainer,
        ),
      _CalcKeyCategory.symbol => (
          bg: cs.primaryContainer,
          fg: cs.onPrimaryContainer,
        ),
      _CalcKeyCategory.function => (
          bg: cs.secondaryContainer,
          fg: cs.onSecondaryContainer,
        ),
      _CalcKeyCategory.digit => (
          bg: cs.surfaceContainerHighest,
          fg: cs.onSurface,
        ),
    };
  }

  Widget _buildKeyButton(
    BuildContext context,
    String keyLabel, {
    double borderRadius = 14,
    double fontSize = 18,
  }) {
    final cs = Theme.of(context).colorScheme;
    final cat = _categoryFor(keyLabel);
    final colors = _colorsFor(cs, cat);

    final widgetChild = keyLabel == '⌫'
        ? Icon(Icons.backspace_outlined, size: fontSize + 1, color: colors.fg)
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              keyLabel,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: cat == _CalcKeyCategory.digit
                    ? FontWeight.w600
                    : FontWeight.w800,
              ),
            ),
          );

    return SizedBox.expand(
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: colors.bg,
          foregroundColor: colors.fg,
          elevation: 0,
          minimumSize: Size.zero,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        onPressed: () {
          if (keyLabel == 'AC') {
            _clearAll();
          } else if (keyLabel == '⌫') {
            _backspace();
          } else if (keyLabel == '=') {
            _evaluate();
          } else {
            _append(keyLabel);
          }
        },
        onLongPress: keyLabel == '⌫' ? _clearAll : null,
        child: keyLabel == '⌫'
            ? Semantics(label: 'Backspace', child: widgetChild)
            : widgetChild,
      ),
    );
  }

  Widget _buildDisplayPanel(ThemeData theme, {bool compact = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(compact ? 10 : NexoraTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Text(
                    _expr.isEmpty ? '0' : _expr,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    style: (compact
                            ? theme.textTheme.titleMedium
                            : theme.textTheme.titleLarge)
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                SizedBox(height: compact ? 2 : 6),
                SizedBox(
                  width: double.infinity,
                  child: SelectableText(
                    _result,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    style: (compact
                            ? theme.textTheme.headlineSmall
                            : theme.textTheme.headlineMedium)
                        ?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_history.isNotEmpty)
          SizedBox(
            height: compact ? 44 : 48,
            child: ListView.separated(
              padding: const EdgeInsets.only(top: 6),
              scrollDirection: Axis.horizontal,
              itemCount: _history.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (c, i) => ActionChip(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                label: Text(_history[i]),
                onPressed: () {
                  final parts = _history[i].split(' = ');
                  setState(() => _expr = parts.first);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSciSection(BuildContext context, {required double rowHeight}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < _sciRows.length; r++) ...[
          if (r > 0) const SizedBox(height: 5),
          SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                for (var c = 0; c < _sciRows[r].length; c++) ...[
                  if (c > 0) const SizedBox(width: 5),
                  Expanded(
                    child: _buildKeyButton(
                      context,
                      _sciRows[r][c],
                      borderRadius: 10,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMainGrid(
    BuildContext context, {
    required double totalHeight,
    bool compact = false,
  }) {
    const gap = 6.0;
    final rowH = ((totalHeight - gap * (_mainRows.length - 1)) / _mainRows.length)
        .clamp(38.0, compact ? 52.0 : 66.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < _mainRows.length; r++) ...[
          if (r > 0) const SizedBox(height: gap),
          SizedBox(
            height: rowH,
            child: Row(
              children: [
                for (var c = 0; c < _mainRows[r].length; c++) ...[
                  if (c > 0) const SizedBox(width: gap),
                  Expanded(
                    child: _buildKeyButton(
                      context,
                      _mainRows[r][c],
                      borderRadius: 14,
                      fontSize: compact ? 16 : 20,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return NexoraScaffold(
      moduleId: 'calculator',
      title: 'Calculator',
      subtitle: 'Compact scientific & expression keypad',
      body: SafeArea(
        child: ResponsivePageContainer(
          maxWidth: 680,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLandscape =
                  constraints.maxWidth > constraints.maxHeight &&
                      constraints.maxHeight < 480;

              if (isLandscape) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            Flexible(
                              child: SingleChildScrollView(
                                child: _buildDisplayPanel(theme, compact: true),
                              ),
                            ),
                            const SizedBox(height: 6),
                            _buildSciSection(context, rowHeight: 36),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 6,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: _buildMainGrid(
                            context,
                            totalHeight: constraints.maxHeight - 12,
                            compact: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),
                  _buildDisplayPanel(theme),
                  const SizedBox(height: 6),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, keypadBox) {
                        const sciRowH = 40.0;
                        const sciTotalH = sciRowH * 2 + 5;
                        final gridAvail = (keypadBox.maxHeight - sciTotalH - 12)
                            .clamp(195.0, 355.0);
                        return SingleChildScrollView(
                          reverse: true,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: keypadBox.maxHeight,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildSciSection(context, rowHeight: sciRowH),
                                const SizedBox(height: 6),
                                _buildMainGrid(
                                  context,
                                  totalHeight: gridAvail,
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
