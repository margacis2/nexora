import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import 'media_queue_logic.dart';
import 'media_subtitle_parser.dart';
import 'nexora_audio_controller.dart';

enum VideoAspectMode {
  fit('Fit'),
  fill('Fill'),
  zoom('Zoom 1.25x'),
  wide169('16:9'),
  classic43('4:3');

  const VideoAspectMode(this.label);
  final String label;
}

/// Full-screen professional Material 3 video player running atop Media3 ExoPlayer.
class VideoPlayerFullScreen extends ConsumerStatefulWidget {
  const VideoPlayerFullScreen({
    super.key,
    required this.playlist,
    this.initialIndex = 0,
  });

  final List<MediaQueueItem> playlist;
  final int initialIndex;

  @override
  ConsumerState<VideoPlayerFullScreen> createState() =>
      _VideoPlayerFullScreenState();
}

class _VideoPlayerFullScreenState extends ConsumerState<VideoPlayerFullScreen> {
  static const _speeds = <double>[
    0.25,
    0.5,
    0.75,
    1.0,
    1.25,
    1.5,
    2.0,
    3.0,
    4.0,
  ];

  late final AppDatabase _db;
  VideoPlayerController? _vc;
  List<VideoAudioTrack> _audioTracks = const [];
  List<Mp4Chapter> _chapters = const [];
  late int _index;

  bool _controlsVisible = true;
  bool _controlsLocked = false;
  bool _rotateLandscape = false;
  bool _backgroundAudio = false;
  bool _loopSingle = false;
  double _speed = 1.0;
  double? _longPressSavedSpeed;
  VideoAspectMode _aspectMode = VideoAspectMode.fit;
  double _pinchBaseScale = 1.0;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  String? _errorNotice;

  // A-B Repeat
  Duration? _abPointA;
  Duration? _abPointB;

  // Subtitles & styling
  List<SubtitleCue> _externalCues = const [];
  String _subtitleName = '';
  double _subtitleDelaySec = 0.0;
  double _subtitleFontSize = 16.0;
  Color _subtitleColor = const Color(0xFFFFFFFF);

  // Gestures HUD feedback
  String? _hudLabel;
  double? _gestureBrightness;
  double? _gestureVolume;
  Duration? _dragSeekTarget;
  Offset? _panStartPos;
  double _startBrightness = 0.5;
  double _startVolume = 0.5;
  Duration _startSeekPos = Duration.zero;
  int _dragMode = 0; // 0=none, 1=bright, 2=vol, 3=seek

  Timer? _hideHudTimer;
  Timer? _sleepTimer;
  Duration? _sleepRemaining;
  Timer? _resumeTimer;

  @override
  void initState() {
    super.initState();
    _db = ref.read(appDatabaseProvider);
    _index = widget.initialIndex.clamp(0, math.max(0, widget.playlist.length - 1));
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    scheduleMicrotask(() => _openVideoAt(_index));
    _resumeTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _saveResumePosition(),
    );
  }

  @override
  void dispose() {
    _hideHudTimer?.cancel();
    _sleepTimer?.cancel();
    _resumeTimer?.cancel();
    _saveResumePosition();
    _vc?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  MediaQueueItem? get _current =>
      (_index >= 0 && _index < widget.playlist.length)
          ? widget.playlist[_index]
          : null;

  Future<void> _openVideoAt(int idx, {Duration? overrideStart}) async {
    if (idx < 0 || idx >= widget.playlist.length) return;
    await _saveResumePosition();
    await _vc?.dispose();
    if (!mounted) return;
    setState(() {
      _index = idx;
      _vc = null;
      _audioTracks = const [];
      _chapters = const [];
      _abPointA = null;
      _abPointB = null;
      _errorNotice = null;
      _position = Duration.zero;
      _duration = Duration.zero;
    });

    final item = widget.playlist[idx];
    Duration resumePos = overrideStart ?? Duration.zero;
    if (overrideStart == null) {
      final saved = await (_db.select(_db.mediaPlaybackStates)
            ..where((t) => t.uri.equals(item.stableId)))
          .getSingleOrNull();
      if (saved != null && saved.positionMs > 1500) {
        resumePos = Duration(milliseconds: saved.positionMs);
      }
    }

    try {
      final opts = VideoPlayerOptions(allowBackgroundPlayback: _backgroundAudio);
      final VideoPlayerController controller;
      if (item.path.isNotEmpty && File(item.path).existsSync()) {
        controller =
            VideoPlayerController.file(File(item.path), videoPlayerOptions: opts);
        unawaited(_probeMp4Chapters(item.path));
      } else if (item.uri.isNotEmpty) {
        controller = VideoPlayerController.contentUri(
          Uri.parse(item.uri),
          videoPlayerOptions: opts,
        );
      } else {
        throw const FileSystemException('Video file missing or inaccessible.');
      }

      await controller.initialize();
      await controller.setPlaybackSpeed(_speed);
      await controller.setLooping(_loopSingle);
      if (resumePos > Duration.zero && resumePos < controller.value.duration) {
        await controller.seekTo(resumePos);
      }

      List<VideoAudioTrack> tracks = const [];
      if (controller.isAudioTrackSupportAvailable()) {
        tracks = await controller.getAudioTracks();
      }

      controller.addListener(() {
        if (!mounted) return;
        final val = controller.value;
        setState(() {
          _position = val.position;
          _duration = val.duration;
          _playing = val.isPlaying;
        });

        if (MediaQueueEngine.shouldLoopAb(
          position: val.position,
          pointA: _abPointA,
          pointB: _abPointB,
        )) {
          controller.seekTo(_abPointA!);
          return;
        }

        if (val.isInitialized &&
            val.duration > Duration.zero &&
            val.position >= val.duration &&
            !val.isLooping) {
          if (_index + 1 < widget.playlist.length) {
            _openVideoAt(_index + 1);
          }
        }
      });

      await controller.play();
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() {
        _vc = controller;
        _audioTracks = tracks;
      });
      _scheduleHideControls();
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorNotice =
              'Unsupported video codec/container or decoder unavailable: $e';
        });
      }
    }
  }

  Future<void> _probeMp4Chapters(String filePath) async {
    try {
      final file = File(filePath);
      final len = await file.length();
      if (len < 64) return;
      final raf = await file.open();
      final tailRead = math.min(len, 512 * 1024);
      await raf.setPosition(len - tailRead);
      final bytes = await raf.read(tailRead);
      await raf.close();
      final chapters = Mp4ChapterParser.extractFromHeaderBytes(bytes);
      if (mounted && chapters.isNotEmpty) {
        setState(() => _chapters = chapters);
      }
    } catch (_) {}
  }

  Future<void> _saveResumePosition() async {
    final item = _current;
    if (item == null || _vc == null) return;
    try {
      await _db.into(_db.mediaPlaybackStates).insertOnConflictUpdate(
            MediaPlaybackStatesCompanion.insert(
              uri: item.stableId,
              title: item.name,
              positionMs: Value(_position.inMilliseconds),
              durationMs: Value(_duration.inMilliseconds),
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    } catch (_) {}
  }

  void _scheduleHideControls() {
    _hideHudTimer?.cancel();
    _hideHudTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _playing && _controlsVisible) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _flashHud(String msg) {
    setState(() => _hudLabel = msg);
    Timer(const Duration(milliseconds: 1100), () {
      if (mounted && _hudLabel == msg) setState(() => _hudLabel = null);
    });
  }

  Future<void> _pickSubtitles() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select SRT, VTT, or ASS subtitle file',
      type: FileType.custom,
      allowedExtensions: const ['srt', 'vtt', 'ass', 'ssa'],
    );
    if (picked == null) return;
    final content = utf8.decode(await picked.readAsBytes(), allowMalformed: true);
    final ext = picked.extension ?? 'srt';
    final cues = NexoraSubtitleParser.parse(content, ext);
    if (!mounted) return;
    setState(() {
      _externalCues = cues;
      _subtitleName = picked.name;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded ${cues.length} subtitle cues')),
    );
  }

  Future<void> _showPlayerSettingsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Playback & Video Tools',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 10),
              Text('Speed (${_speed}x)',
                  style: Theme.of(ctx).textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in _speeds)
                    ChoiceChip(
                      label: Text('${s}x'),
                      selected: _speed == s,
                      onSelected: (_) {
                        setState(() => _speed = s);
                        setModal(() {});
                        _vc?.setPlaybackSpeed(s);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Aspect Ratio', style: Theme.of(ctx).textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in VideoAspectMode.values)
                    ChoiceChip(
                      label: Text(m.label),
                      selected: _aspectMode == m,
                      onSelected: (_) {
                        setState(() => _aspectMode = m);
                        setModal(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text('A-B Repeat Loop', style: Theme.of(ctx).textTheme.labelLarge),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _abPointA = _position);
                      setModal(() {});
                    },
                    child: Text(
                      _abPointA == null ? 'Set A' : 'A: ${_fmt(_abPointA!)}',
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _abPointB = _position);
                      setModal(() {});
                    },
                    child: Text(
                      _abPointB == null ? 'Set B' : 'B: ${_fmt(_abPointB!)}',
                    ),
                  ),
                  if (_abPointA != null || _abPointB != null)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _abPointA = null;
                          _abPointB = null;
                        });
                        setModal(() {});
                      },
                      child: const Text('Clear A-B'),
                    ),
                ],
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Loop current video'),
                value: _loopSingle,
                onChanged: (v) {
                  setState(() => _loopSingle = v);
                  setModal(() {});
                  _vc?.setLooping(v);
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Allow background audio'),
                subtitle: const Text('Continues audio when app minimizes'),
                value: _backgroundAudio,
                onChanged: (v) async {
                  final pos = _position;
                  setState(() => _backgroundAudio = v);
                  setModal(() {});
                  await _openVideoAt(_index, overrideStart: pos);
                },
              ),
              const Divider(),
              Text('Subtitles (SRT / VTT / ASS)',
                  style: Theme.of(ctx).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await _pickSubtitles();
                      setModal(() {});
                    },
                    icon: const Icon(Icons.subtitles_outlined, size: 18),
                    label: Text(
                      _subtitleName.isEmpty ? 'Load Subtitle File' : _subtitleName,
                    ),
                  ),
                  if (_externalCues.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _externalCues = const [];
                          _subtitleName = '';
                        });
                        setModal(() {});
                      },
                      child: const Text('Clear'),
                    ),
                ],
              ),
              Row(
                children: [
                  const Text('Delay: '),
                  Expanded(
                    child: Slider(
                      value: _subtitleDelaySec,
                      min: -5.0,
                      max: 5.0,
                      divisions: 40,
                      label: '${_subtitleDelaySec.toStringAsFixed(1)}s',
                      onChanged: (v) {
                        setState(() => _subtitleDelaySec = v);
                        setModal(() {});
                      },
                    ),
                  ),
                  Text('${_subtitleDelaySec.toStringAsFixed(1)}s'),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Small'),
                    selected: _subtitleFontSize == 13.0,
                    onSelected: (_) {
                      setState(() => _subtitleFontSize = 13.0);
                      setModal(() {});
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Medium'),
                    selected: _subtitleFontSize == 16.0,
                    onSelected: (_) {
                      setState(() => _subtitleFontSize = 16.0);
                      setModal(() {});
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Large'),
                    selected: _subtitleFontSize == 21.0,
                    onSelected: (_) {
                      setState(() => _subtitleFontSize = 21.0);
                      setModal(() {});
                    },
                  ),
                  ChoiceChip(
                    label: const Text('White'),
                    selected: _subtitleColor == const Color(0xFFFFFFFF),
                    onSelected: (_) {
                      setState(() => _subtitleColor = const Color(0xFFFFFFFF));
                      setModal(() {});
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Yellow'),
                    selected: _subtitleColor == const Color(0xFFFFEB3B),
                    onSelected: (_) {
                      setState(() => _subtitleColor = const Color(0xFFFFEB3B));
                      setModal(() {});
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Cyan'),
                    selected: _subtitleColor == const Color(0xFF00E5FF),
                    onSelected: (_) {
                      setState(() => _subtitleColor = const Color(0xFF00E5FF));
                      setModal(() {});
                    },
                  ),
                ],
              ),
              if (_audioTracks.isNotEmpty) ...[
                const Divider(),
                Text('Audio Track', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final tr in _audioTracks)
                      ChoiceChip(
                        label: Text(tr.label ?? tr.language ?? tr.id),
                        selected: tr.isSelected,
                        onSelected: (_) {
                          _vc?.selectAudioTrack(tr.id);
                          Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
              ],
              const Divider(),
              Text('Sleep Timer', style: Theme.of(ctx).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final mins in [0, 10, 15, 30, 45, 60])
                    ChoiceChip(
                      label: Text(mins == 0 ? 'Off' : '${mins}m'),
                      selected: mins == 0
                          ? _sleepRemaining == null
                          : _sleepRemaining != null,
                      onSelected: (_) {
                        _sleepTimer?.cancel();
                        if (mins == 0) {
                          setState(() => _sleepRemaining = null);
                        } else {
                          setState(() =>
                              _sleepRemaining = Duration(minutes: mins));
                          _sleepTimer = Timer.periodic(
                            const Duration(seconds: 1),
                            (t) {
                              final rem = _sleepRemaining;
                              if (rem == null ||
                                  rem <= const Duration(seconds: 1)) {
                                t.cancel();
                                if (mounted) {
                                  setState(() => _sleepRemaining = null);
                                  _vc?.pause();
                                }
                              } else if (mounted) {
                                setState(
                                  () => _sleepRemaining =
                                      rem - const Duration(seconds: 1),
                                );
                              }
                            },
                          );
                        }
                        setModal(() {});
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChaptersSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: _chapters.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No embedded MP4 chapter boxes detected in this file.',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                itemCount: _chapters.length,
                itemBuilder: (_, i) {
                  final ch = _chapters[i];
                  return ListTile(
                    leading: Text(_fmt(ch.start)),
                    title: Text(ch.title),
                    onTap: () {
                      Navigator.pop(ctx);
                      _vc?.seekTo(ch.start);
                    },
                  );
                },
              ),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  Widget _buildVideoSurface(VideoPlayerController vc) {
    final nativeRatio = vc.value.aspectRatio > 0 ? vc.value.aspectRatio : 16 / 9;
    final screenRatio = MediaQuery.sizeOf(context).aspectRatio;
    final boxFit = switch (_aspectMode) {
      VideoAspectMode.fill => BoxFit.cover,
      VideoAspectMode.zoom => BoxFit.cover,
      _ => BoxFit.contain,
    };
    final targetRatio = switch (_aspectMode) {
      VideoAspectMode.wide169 => 16 / 9,
      VideoAspectMode.classic43 => 4 / 3,
      _ => nativeRatio,
    };

    Widget playerChild = FittedBox(
      fit: boxFit,
      child: SizedBox(
        width: targetRatio * 1000,
        height: 1000,
        child: VideoPlayer(vc),
      ),
    );
    if (_aspectMode == VideoAspectMode.zoom || _pinchBaseScale > 1.05) {
      playerChild = Transform.scale(
        scale: _aspectMode == VideoAspectMode.zoom
            ? math.max(1.25, screenRatio / nativeRatio)
            : _pinchBaseScale,
        child: playerChild,
      );
    }
    return ClipRect(child: Center(child: playerChild));
  }

  @override
  Widget build(BuildContext context) {
    final item = _current;
    final vc = _vc;
    final activeSub = NexoraSubtitleParser.activeCueAt(
      _externalCues,
      _position,
      delay: Duration(milliseconds: (_subtitleDelaySec * 1000).round()),
    );
    final box = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_controlsLocked) {
              _flashHud('Locked — tap Unlock pill');
              return;
            }
            setState(() => _controlsVisible = !_controlsVisible);
            if (_controlsVisible) _scheduleHideControls();
          },
          onDoubleTapDown: (details) async {
            if (_controlsLocked || vc == null) return;
            final isLeft = details.localPosition.dx < constraints.maxWidth / 2;
            final delta = isLeft ? -10 : 10;
            final target = Duration(
              milliseconds: (_position.inMilliseconds + delta * 1000)
                  .clamp(0, _duration.inMilliseconds),
            );
            await vc.seekTo(target);
            _flashHud(isLeft ? '⏪ -10s' : '⏩ +10s');
          },
          onLongPressStart: (_) {
            if (_controlsLocked || vc == null) return;
            _longPressSavedSpeed = _speed;
            vc.setPlaybackSpeed(2.0);
            _flashHud('2x Speed');
          },
          onLongPressEnd: (_) {
            if (_longPressSavedSpeed != null && vc != null) {
              vc.setPlaybackSpeed(_longPressSavedSpeed!);
              _longPressSavedSpeed = null;
            }
          },
          onScaleStart: (details) async {
            if (_controlsLocked) return;
            _panStartPos = details.localFocalPoint;
            _dragMode = 0;
            _startSeekPos = _position;
            _startBrightness = await NexoraMediaBridge.getWindowBrightness();
            _startVolume = await NexoraMediaBridge.getMusicVolume();
          },
          onScaleUpdate: (details) {
            if (_controlsLocked) return;
            if (details.pointerCount >= 2) {
              setState(() {
                _pinchBaseScale = details.scale.clamp(1.0, 2.2);
                _aspectMode = _pinchBaseScale > 1.15
                    ? VideoAspectMode.fill
                    : VideoAspectMode.fit;
              });
              return;
            }
            final start = _panStartPos;
            if (start == null) return;
            final dx = details.localFocalPoint.dx - start.dx;
            final dy = details.localFocalPoint.dy - start.dy;
            if (_dragMode == 0 && (dx.abs() > 14 || dy.abs() > 14)) {
              if (dx.abs() > dy.abs()) {
                _dragMode = 3; // horizontal seek
              } else {
                _dragMode = start.dx < constraints.maxWidth / 2 ? 1 : 2;
              }
            }
            if (_dragMode == 1) {
              final nextB = (_startBrightness - dy / 240).clamp(0.02, 1.0);
              setState(() {
                _gestureBrightness = nextB;
                _hudLabel = 'Brightness ${(nextB * 100).round()}%';
              });
              NexoraMediaBridge.setWindowBrightness(nextB);
            } else if (_dragMode == 2) {
              final nextV = (_startVolume - dy / 240).clamp(0.0, 1.0);
              setState(() {
                _gestureVolume = nextV;
                _hudLabel = 'Volume ${(nextV * 100).round()}%';
              });
              NexoraMediaBridge.setMusicVolume(nextV);
            } else if (_dragMode == 3 && _duration > Duration.zero) {
              final secDelta = (dx / 6).round();
              final targetMs = (_startSeekPos.inMilliseconds + secDelta * 1000)
                  .clamp(0, _duration.inMilliseconds);
              final target = Duration(milliseconds: targetMs);
              setState(() {
                _dragSeekTarget = target;
                _hudLabel =
                    '${secDelta >= 0 ? "+" : ""}${secDelta}s → ${_fmt(target)}';
              });
            }
          },
          onScaleEnd: (_) async {
            if (_dragMode == 3 && _dragSeekTarget != null && vc != null) {
              await vc.seekTo(_dragSeekTarget!);
            }
            setState(() {
              _dragMode = 0;
              _dragSeekTarget = null;
              _gestureBrightness = null;
              _gestureVolume = null;
              _hudLabel = null;
            });
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_errorNotice != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _errorNotice!,
                      style: TextStyle(color: box.errorContainer),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (vc != null && vc.value.isInitialized)
                _buildVideoSurface(vc)
              else
                const Center(child: CircularProgressIndicator()),

              // Subtitles overlay
              if (activeSub != null ||
                  (vc != null && vc.value.caption.text.isNotEmpty))
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: _controlsVisible ? 88 : 28,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x99000000),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        activeSub?.text ?? vc!.value.caption.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _subtitleColor,
                          fontSize: _subtitleFontSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

              // Center Gesture HUD
              if (_hudLabel != null ||
                  _gestureBrightness != null ||
                  _gestureVolume != null)
                Center(
                  child: Card(
                    color: const Color(0xB3000000),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Text(
                        _hudLabel ?? '',
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

              // Lock toggle pill when locked
              if (_controlsLocked)
                Positioned(
                  top: 24,
                  left: 16,
                  child: FilledButton.tonalIcon(
                    onPressed: () => setState(() {
                      _controlsLocked = false;
                      _controlsVisible = true;
                    }),
                    icon: const Icon(Icons.lock_open_rounded, size: 18),
                    label: const Text('Unlock'),
                  ),
                ),

              // Auto-hiding Material 3 HUD
              if (_controlsVisible && !_controlsLocked)
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 28, 8, 12),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xBB000000), Color(0x00000000)],
                        ),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              item?.name ?? 'Video',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFFFFFFF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Chapters',
                            onPressed: _showChaptersSheet,
                            icon: const Icon(
                              Icons.bookmarks_outlined,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Rotate',
                            onPressed: () {
                              final next = !_rotateLandscape;
                              setState(() => _rotateLandscape = next);
                              SystemChrome.setPreferredOrientations(
                                next
                                    ? const [
                                        DeviceOrientation.landscapeLeft,
                                        DeviceOrientation.landscapeRight,
                                      ]
                                    : const [DeviceOrientation.portraitUp],
                              );
                            },
                            icon: const Icon(
                              Icons.screen_rotation_rounded,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                          if (!kIsWeb && Platform.isAndroid)
                            IconButton(
                              tooltip: 'Picture-in-Picture',
                              onPressed: () => ref
                                  .read(androidPlatformBridgeProvider)
                                  .enterPictureInPicture(),
                              icon: const Icon(
                                Icons.picture_in_picture_alt_rounded,
                                color: Color(0xFFFFFFFF),
                              ),
                            ),
                          IconButton(
                            tooltip: 'Lock controls',
                            onPressed: () =>
                                setState(() => _controlsLocked = true),
                            icon: const Icon(
                              Icons.lock_outline_rounded,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Settings',
                            onPressed: _showPlayerSettingsSheet,
                            icon: const Icon(
                              Icons.tune_rounded,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 22),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Color(0xCC000000), Color(0x00000000)],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                _fmt(_position),
                                style: const TextStyle(color: Color(0xFFFFFFFF)),
                              ),
                              Expanded(
                                child: Slider(
                                  value: _position.inMilliseconds
                                      .clamp(
                                        0,
                                        math.max(1, _duration.inMilliseconds),
                                      )
                                      .toDouble(),
                                  max: math.max(1, _duration.inMilliseconds)
                                      .toDouble(),
                                  onChanged: (v) => vc?.seekTo(
                                    Duration(milliseconds: v.round()),
                                  ),
                                ),
                              ),
                              Text(
                                _fmt(_duration),
                                style: const TextStyle(color: Color(0xFFFFFFFF)),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Previous in folder',
                                onPressed: _index > 0
                                    ? () => _openVideoAt(_index - 1)
                                    : null,
                                icon: const Icon(
                                  Icons.skip_previous_rounded,
                                  color: Color(0xFFFFFFFF),
                                ),
                              ),
                              IconButton(
                                iconSize: 38,
                                onPressed: () {
                                  if (vc == null) return;
                                  if (vc.value.isPlaying) {
                                    vc.pause();
                                  } else {
                                    vc.play();
                                  }
                                },
                                icon: Icon(
                                  _playing
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_filled_rounded,
                                  color: const Color(0xFFFFFFFF),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Next in folder',
                                onPressed:
                                    _index + 1 < widget.playlist.length
                                        ? () => _openVideoAt(_index + 1)
                                        : null,
                                icon: const Icon(
                                  Icons.skip_next_rounded,
                                  color: Color(0xFFFFFFFF),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
