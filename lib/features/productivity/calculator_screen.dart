import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme/nexora_theme.dart';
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

/// Offline scientific calculator with expression editing and local history.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _expr = '';
  String _result = '0';
  final List<String> _history = [];

  void _append(String token) {
    setState(() => _expr += token);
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
    } catch (_) {
      setState(() => _result = 'Error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const buttons = [
      ['sin(', 'cos(', 'tan(', 'sqrt('],
      ['(', ')', '^', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '-'],
      ['1', '2', '3', '+'],
      ['0', '.', 'C', '='],
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Calculator')),
      body: SafeArea(
        child: ResponsivePageContainer(
          maxWidth: 520,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          _expr.isEmpty ? '0' : _expr,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: SelectableText(
                          _result,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.headlineMedium?.copyWith(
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
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    scrollDirection: Axis.horizontal,
                    itemCount: _history.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (c, i) => ActionChip(
                      label: Text(_history[i]),
                      onPressed: () {
                        final parts = _history[i].split(' = ');
                        setState(() => _expr = parts.first);
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: Column(
                  children: [
                    for (final row in buttons)
                      Expanded(
                        child: Row(
                          children: [
                            for (final key in row)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: FilledButton.tonal(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: key == '='
                                          ? theme.colorScheme.primary
                                          : null,
                                      foregroundColor: key == '='
                                          ? theme.colorScheme.onPrimary
                                          : null,
                                    ),
                                    onPressed: () {
                                      if (key == 'C') {
                                        setState(() {
                                          _expr = '';
                                          _result = '0';
                                        });
                                      } else if (key == '=') {
                                        _evaluate();
                                      } else {
                                        _append(key);
                                      }
                                    },
                                    child: Text(
                                      key,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
