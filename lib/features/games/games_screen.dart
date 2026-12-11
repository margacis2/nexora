import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Offline-first Games Hub with built-in starter arcade/puzzle games,
/// installed `.nexora` HTML5/Canvas games, and Java ME optional module info.
class GamesScreen extends ConsumerStatefulWidget {
  const GamesScreen({super.key});

  @override
  ConsumerState<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends ConsumerState<GamesScreen> {
  int _snakeHigh = 0;
  int _memoryBestMoves = 0;
  bool _soundEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadScores();
  }

  Future<void> _loadScores() async {
    final db = ref.read(appDatabaseProvider);
    final snakeRaw = await db.getSetting('games_snake_high');
    final memRaw = await db.getSetting('games_memory_best');
    if (mounted) {
      setState(() {
        _snakeHigh = int.tryParse(snakeRaw ?? '') ?? 0;
        _memoryBestMoves = int.tryParse(memRaw ?? '') ?? 0;
      });
    }
  }

  Future<void> _saveSnakeHigh(int score) async {
    if (score <= _snakeHigh) return;
    setState(() => _snakeHigh = score);
    await ref.read(appDatabaseProvider).setSetting('games_snake_high', '$score');
  }

  Future<void> _saveMemoryBest(int moves) async {
    if (_memoryBestMoves != 0 && moves >= _memoryBestMoves) return;
    setState(() => _memoryBestMoves = moves);
    await ref.read(appDatabaseProvider).setSetting('games_memory_best', '$moves');
  }

  @override
  Widget build(BuildContext context) {
    final installed = ref.watch(installedMiniAppsProvider).value ?? const [];
    final gameMiniApps = installed
        .where((a) => a.type == MiniAppType.game.serializedName)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NEXORA Games'),
        actions: [
          IconButton(
            tooltip: _soundEnabled ? 'Mute sound cues' : 'Enable sound cues',
            onPressed: () => setState(() => _soundEnabled = !_soundEnabled),
            icon: Icon(
              _soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Create Game in Studio',
            onPressed: () => context.push('/studio'),
            icon: const Icon(Icons.construction_rounded),
          ),
        ],
      ),
      body: ResponsivePageContainer(
        child: ListView(
          padding: const EdgeInsets.all(NexoraTokens.spaceMd),
          children: [
            const NexoraSectionHeader(
              title: 'Offline Starter Games',
              subtitle: 'Zero ads, zero network required, local high scores',
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.route_rounded)),
                title: const Text('Classic Snake'),
                subtitle: Text('High Score: $_snakeHigh • Arcade'),
                trailing: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _SnakeGameScreen(
                        soundEnabled: _soundEnabled,
                        highScore: _snakeHigh,
                        onNewHighScore: _saveSnakeHigh,
                      ),
                    ),
                  ),
                  child: const Text('Play'),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.grid_view_rounded)),
                title: const Text('Memory Match'),
                subtitle: Text(
                  _memoryBestMoves > 0
                      ? 'Best: $_memoryBestMoves moves • Puzzle'
                      : 'Match all 8 pairs • Puzzle',
                ),
                trailing: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _MemoryGameScreen(
                        soundEnabled: _soundEnabled,
                        onWin: _saveMemoryBest,
                      ),
                    ),
                  ),
                  child: const Text('Play'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            NexoraSectionHeader(
              title: 'Installed Game Mini-Apps (${gameMiniApps.length})',
              subtitle: 'HTML5 / Canvas / WebGL .nexora games',
              actionLabel: 'Store',
              onAction: () => context.push('/store'),
            ),
            const SizedBox(height: 8),
            if (gameMiniApps.isEmpty)
              const NexoraCard(
                child: Text(
                  'No external .nexora games installed yet. Open Mini-App Studio to build one from the Tap Dodger template, or install games from the Store.',
                ),
              )
            else
              for (final g in gameMiniApps)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.sports_esports_rounded),
                    title: Text(g.name),
                    subtitle: Text('${g.developer} • v${g.version}'),
                    trailing: FilledButton(
                      onPressed: () => context.push(
                        '/miniapp/${Uri.encodeComponent(g.id)}',
                      ),
                      child: const Text('Play'),
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            const NexoraSectionHeader(
              title: 'Java ME (.jar / .jad) Optional Module',
              subtitle: 'Out-of-APK architecture & licensing',
            ),
            const SizedBox(height: 8),
            const NexoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sandboxed J2ME Runtime (Optional Downloadable Pack)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'To keep the core NEXORA APK small and avoid GPLv3 copyleft mixing in the base binary, Java ME (.jar/.jad) execution is designed as a separately downloadable module pack rather than bundled inside the core APK. Imported JAR files are never executed with unrestricted host Android permissions.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Dir { up, down, left, right }

class _SnakeGameScreen extends StatefulWidget {
  const _SnakeGameScreen({
    required this.soundEnabled,
    required this.highScore,
    required this.onNewHighScore,
  });

  final bool soundEnabled;
  final int highScore;
  final Future<void> Function(int score) onNewHighScore;

  @override
  State<_SnakeGameScreen> createState() => _SnakeGameScreenState();
}

class _SnakeGameScreenState extends State<_SnakeGameScreen> {
  static const int _grid = 16;
  final Random _rng = Random();
  List<Point<int>> _snake = [const Point(8, 8), const Point(7, 8)];
  Point<int> _food = const Point(12, 8);
  _Dir _dir = _Dir.right;
  bool _paused = false;
  bool _gameOver = false;
  int _score = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startLoop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startLoop() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 170), (_) {
      if (!mounted || _paused || _gameOver) return;
      _step();
    });
  }

  void _reset() {
    setState(() {
      _snake = [const Point(8, 8), const Point(7, 8)];
      _food = const Point(12, 8);
      _dir = _Dir.right;
      _paused = false;
      _gameOver = false;
      _score = 0;
    });
  }

  void _step() {
    final head = _snake.first;
    final next = switch (_dir) {
      _Dir.up => Point(head.x, head.y - 1),
      _Dir.down => Point(head.x, head.y + 1),
      _Dir.left => Point(head.x - 1, head.y),
      _Dir.right => Point(head.x + 1, head.y),
    };
    if (next.x < 0 ||
        next.y < 0 ||
        next.x >= _grid ||
        next.y >= _grid ||
        _snake.contains(next)) {
      if (widget.soundEnabled) HapticFeedback.heavyImpact();
      setState(() => _gameOver = true);
      widget.onNewHighScore(_score);
      return;
    }

    final ate = next == _food;
    setState(() {
      _snake = [next, ..._snake];
      if (!ate) {
        _snake.removeLast();
      } else {
        _score += 10;
        if (widget.soundEnabled) HapticFeedback.lightImpact();
        var candidate = Point(_rng.nextInt(_grid), _rng.nextInt(_grid));
        while (_snake.contains(candidate)) {
          candidate = Point(_rng.nextInt(_grid), _rng.nextInt(_grid));
        }
        _food = candidate;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final best = max(widget.highScore, _score);
    return Scaffold(
      appBar: AppBar(
        title: Text('Snake • Score $_score (Best $best)'),
        actions: [
          IconButton(
            tooltip: _paused ? 'Resume' : 'Pause',
            onPressed: () => setState(() => _paused = !_paused),
            icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
          ),
          IconButton(
            tooltip: 'Restart',
            onPressed: _reset,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  margin: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B0D14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _grid * _grid,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _grid,
                    ),
                    itemBuilder: (_, idx) {
                      final pt = Point(idx % _grid, idx ~/ _grid);
                      final isHead = _snake.first == pt;
                      final isBody = _snake.contains(pt);
                      final isFood = _food == pt;
                      Color color = Colors.transparent;
                      if (isHead) {
                        color = const Color(0xFF06B6D4);
                      } else if (isBody) {
                        color = const Color(0xFF4F46E5);
                      } else if (isFood) {
                        color = const Color(0xFFFF6B6B);
                      }
                      return Container(
                        margin: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (_gameOver)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: _reset,
                child: const Text('Game Over — Play Again'),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              children: [
                IconButton.filledTonal(
                  onPressed: () {
                    if (_dir != _Dir.down) _dir = _Dir.up;
                  },
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      onPressed: () {
                        if (_dir != _Dir.right) _dir = _Dir.left;
                      },
                      icon: const Icon(Icons.keyboard_arrow_left_rounded),
                    ),
                    const SizedBox(width: 48),
                    IconButton.filledTonal(
                      onPressed: () {
                        if (_dir != _Dir.left) _dir = _Dir.right;
                      },
                      icon: const Icon(Icons.keyboard_arrow_right_rounded),
                    ),
                  ],
                ),
                IconButton.filledTonal(
                  onPressed: () {
                    if (_dir != _Dir.up) _dir = _Dir.down;
                  },
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryGameScreen extends StatefulWidget {
  const _MemoryGameScreen({
    required this.soundEnabled,
    required this.onWin,
  });

  final bool soundEnabled;
  final Future<void> Function(int moves) onWin;

  @override
  State<_MemoryGameScreen> createState() => _MemoryGameScreenState();
}

class _MemoryGameScreenState extends State<_MemoryGameScreen> {
  static const _icons = [
    Icons.rocket_launch_rounded,
    Icons.bolt_rounded,
    Icons.star_rounded,
    Icons.favorite_rounded,
    Icons.music_note_rounded,
    Icons.lightbulb_rounded,
    Icons.shield_rounded,
    Icons.explore_rounded,
  ];

  late List<int> _cards;
  final Set<int> _matched = {};
  final List<int> _flipped = [];
  int _moves = 0;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final deck = [
      for (var i = 0; i < _icons.length; i++) ...[i, i],
    ]..shuffle();
    setState(() {
      _cards = deck;
      _matched.clear();
      _flipped.clear();
      _moves = 0;
      _locked = false;
    });
  }

  Future<void> _tapCard(int index) async {
    if (_locked || _matched.contains(index) || _flipped.contains(index)) {
      return;
    }
    setState(() => _flipped.add(index));
    if (_flipped.length == 2) {
      _moves++;
      final a = _flipped[0];
      final b = _flipped[1];
      if (_cards[a] == _cards[b]) {
        if (widget.soundEnabled) HapticFeedback.lightImpact();
        setState(() {
          _matched.addAll([a, b]);
          _flipped.clear();
        });
        if (_matched.length == _cards.length) {
          await widget.onWin(_moves);
        }
      } else {
        _locked = true;
        await Future<void>.delayed(const Duration(milliseconds: 550));
        if (mounted) {
          setState(() {
            _flipped.clear();
            _locked = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final won = _matched.length == _cards.length;
    return Scaffold(
      appBar: AppBar(
        title: Text('Memory Match • $_moves moves'),
        actions: [
          IconButton(
            tooltip: 'Restart',
            onPressed: _reset,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (won)
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton(
                onPressed: _reset,
                child: Text('Solved in $_moves moves! Play Again'),
              ),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cards.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemBuilder: (_, idx) {
                final open = _matched.contains(idx) || _flipped.contains(idx);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _tapCard(idx),
                  child: Container(
                    decoration: BoxDecoration(
                      color: open
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      open ? _icons[_cards[idx]] : Icons.question_mark_rounded,
                      size: 28,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
