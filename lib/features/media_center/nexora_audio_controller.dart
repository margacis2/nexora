import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import 'media_queue_logic.dart';

class NexoraMediaBridge {
  NexoraMediaBridge._();

  static const MethodChannel _ch = MethodChannel('com.nexora.app/media');

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static Future<List<Map<String, dynamic>>> queryVideos() async {
    if (!isAndroid) return const [];
    try {
      final raw = await _ch.invokeListMethod<dynamic>('queryMediaStoreVideos');
      return (raw ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<List<Map<String, dynamic>>> queryAudio() async {
    if (!isAndroid) return const [];
    try {
      final raw = await _ch.invokeListMethod<dynamic>('queryMediaStoreAudio');
      return (raw ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<Uint8List?> loadVideoThumbnail({
    required String contentUri,
    required String path,
  }) async {
    if (!isAndroid) return null;
    try {
      return await _ch.invokeMethod<Uint8List>('loadVideoThumbnail', {
        'contentUri': contentUri,
        'path': path,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> loadAudioAlbumArt({
    required String albumId,
    required String path,
  }) async {
    if (!isAndroid) return null;
    try {
      return await _ch.invokeMethod<Uint8List>('loadAudioAlbumArt', {
        'albumId': albumId,
        'path': path,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<double> getWindowBrightness() async {
    if (!isAndroid) return 0.5;
    try {
      final val = await _ch.invokeMethod<double>('getWindowBrightness') ?? -1;
      return val < 0 ? 0.5 : val.clamp(0.02, 1.0);
    } catch (_) {
      return 0.5;
    }
  }

  static Future<void> setWindowBrightness(double brightness) async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod<bool>(
        'setWindowBrightness',
        {'brightness': brightness},
      );
    } catch (_) {}
  }

  static Future<double> getMusicVolume() async {
    if (!isAndroid) return 0.5;
    try {
      return (await _ch.invokeMethod<double>('getMusicVolume') ?? 0.5)
          .clamp(0.0, 1.0);
    } catch (_) {
      return 0.5;
    }
  }

  static Future<void> setMusicVolume(double fraction) async {
    if (!isAndroid) return;
    try {
      await _ch.invokeMethod<bool>('setMusicVolume', {'volume': fraction});
    } catch (_) {}
  }
}

class NexoraAudioState {
  const NexoraAudioState({
    this.queue = const [],
    this.currentIndex = -1,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.shuffle = false,
    this.repeat = MediaRepeatMode.off,
    this.speed = 1.0,
    this.equalizerEnabled = false,
    this.sleepTimerRemaining,
    this.errorMessage,
    this.activeArtBytes,
  });

  final List<MediaQueueItem> queue;
  final int currentIndex;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final bool shuffle;
  final MediaRepeatMode repeat;
  final double speed;
  final bool equalizerEnabled;
  final Duration? sleepTimerRemaining;
  final String? errorMessage;
  final Uint8List? activeArtBytes;

  MediaQueueItem? get activeTrack =>
      (currentIndex >= 0 && currentIndex < queue.length)
          ? queue[currentIndex]
          : null;

  NexoraAudioState copyWith({
    List<MediaQueueItem>? queue,
    int? currentIndex,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    bool? shuffle,
    MediaRepeatMode? repeat,
    double? speed,
    bool? equalizerEnabled,
    Duration? sleepTimerRemaining,
    bool clearSleepTimer = false,
    String? errorMessage,
    bool clearError = false,
    Uint8List? activeArtBytes,
    bool clearArt = false,
  }) {
    return NexoraAudioState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      shuffle: shuffle ?? this.shuffle,
      repeat: repeat ?? this.repeat,
      speed: speed ?? this.speed,
      equalizerEnabled: equalizerEnabled ?? this.equalizerEnabled,
      sleepTimerRemaining: clearSleepTimer
          ? null
          : (sleepTimerRemaining ?? this.sleepTimerRemaining),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      activeArtBytes: clearArt ? null : (activeArtBytes ?? this.activeArtBytes),
    );
  }
}

final nexoraAudioProvider =
    NotifierProvider<NexoraAudioController, NexoraAudioState>(
  NexoraAudioController.new,
);

/// Global background-capable gapless audio controller wired with Android
/// Equalizer, MediaSession notifications, and lock-screen/headset controls.
class NexoraAudioController extends Notifier<NexoraAudioState> {
  AudioPlayer? _player;
  AndroidEqualizer? _equalizer;
  Timer? _sleepCountdownTimer;
  Timer? _resumePersistTimer;
  bool _channelHooked = false;
  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  NexoraAudioState build() {
    ref.onDispose(() {
      _sleepCountdownTimer?.cancel();
      _resumePersistTimer?.cancel();
      for (final s in _subs) {
        s.cancel();
      }
      _player?.dispose();
    });
    return const NexoraAudioState();
  }

  AndroidEqualizer? get equalizer => _equalizer;

  Future<AudioPlayer> _ensurePlayer() async {
    if (_player != null) return _player!;

    if (!_channelHooked && NexoraMediaBridge.isAndroid) {
      _channelHooked = true;
      NexoraMediaBridge._ch.setMethodCallHandler((call) async {
        if (call.method == 'onMediaSessionAction') {
          final args = (call.arguments as Map?) ?? const {};
          final action = args['action'] as String?;
          switch (action) {
            case 'play':
              await resume();
            case 'pause':
              await pause();
            case 'toggle':
              await togglePlayPause();
            case 'next':
              await next();
            case 'prev':
              await previous();
            case 'seek':
              final posMs = (args['positionMs'] as num?)?.toInt();
              if (posMs != null) {
                await seek(Duration(milliseconds: posMs));
              }
            case 'stop':
              await stopAndClear();
          }
        }
        return null;
      });
    }

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}

    if (NexoraMediaBridge.isAndroid) {
      _equalizer = AndroidEqualizer();
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [_equalizer!]),
      );
    } else {
      _player = AudioPlayer();
    }

    final p = _player!;
    _subs.add(
      p.positionStream.listen((pos) {
        state = state.copyWith(position: pos);
      }),
    );
    _subs.add(
      p.durationStream.listen((dur) {
        if (dur != null) state = state.copyWith(duration: dur);
      }),
    );
    _subs.add(
      p.currentIndexStream.listen((idx) {
        if (idx != null && idx >= 0 && idx < state.queue.length) {
          state = state.copyWith(currentIndex: idx);
          _refreshArtworkAndNotification();
        }
      }),
    );
    _subs.add(
      p.playerStateStream.listen((ps) {
        state = state.copyWith(isPlaying: ps.playing);
        _pushMediaSessionUpdate();
      }),
    );
    _subs.add(
      p.playbackEventStream.listen(
        (_) {},
        onError: (Object e, StackTrace _) {
          state = state.copyWith(
            errorMessage: 'Audio codec or playback error: $e',
          );
        },
      ),
    );
    _resumePersistTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _saveResumeState(),
    );
    return p;
  }

  Future<void> playQueue(
    List<MediaQueueItem> items, {
    int initialIndex = 0,
  }) async {
    if (items.isEmpty) return;
    final safeIdx = initialIndex.clamp(0, items.length - 1);
    final player = await _ensurePlayer();
    state = state.copyWith(
      queue: List<MediaQueueItem>.of(items),
      currentIndex: safeIdx,
      clearError: true,
      clearArt: true,
    );

    try {
      final sources = items.map(_toAudioSource).toList(growable: false);
      await player.setAudioSources(
        sources,
        initialIndex: safeIdx,
        preload: true,
      );
      await player.setSpeed(state.speed);
      await player.setShuffleModeEnabled(state.shuffle);
      await player.setLoopMode(_toLoopMode(state.repeat));
      unawaited(player.play());
      unawaited(_refreshArtworkAndNotification());
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Cannot play audio format/source: $e',
      );
    }
  }

  AudioSource _toAudioSource(MediaQueueItem item) {
    if (item.path.isNotEmpty && File(item.path).existsSync()) {
      return AudioSource.file(item.path);
    }
    if (item.uri.isNotEmpty) {
      return AudioSource.uri(Uri.parse(item.uri));
    }
    return AudioSource.file(item.path);
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    final p = await _ensurePlayer();
    await p.seek(Duration.zero, index: index);
    await p.play();
  }

  Future<void> togglePlayPause() async {
    if (_player == null) return;
    if (_player!.playing) {
      await pause();
    } else {
      await resume();
    }
  }

  Future<void> pause() async {
    await _player?.pause();
    await _saveResumeState();
    _pushMediaSessionUpdate();
  }

  Future<void> resume() async {
    await _player?.play();
    _pushMediaSessionUpdate();
  }

  Future<void> next() async {
    final p = _player;
    if (p == null || state.queue.isEmpty) return;
    if (p.hasNext) {
      await p.seekToNext();
    } else if (state.repeat == MediaRepeatMode.all) {
      await p.seek(Duration.zero, index: 0);
    }
  }

  Future<void> previous() async {
    final p = _player;
    if (p == null || state.queue.isEmpty) return;
    if (state.position.inSeconds > 3) {
      await p.seek(Duration.zero);
    } else if (p.hasPrevious) {
      await p.seekToPrevious();
    }
  }

  Future<void> seek(Duration position) async {
    await _player?.seek(position);
  }

  Future<void> toggleShuffle() async {
    final nextVal = !state.shuffle;
    state = state.copyWith(shuffle: nextVal);
    await _player?.setShuffleModeEnabled(nextVal);
  }

  Future<void> cycleRepeat() async {
    final nextMode = MediaRepeatMode
        .values[(state.repeat.index + 1) % MediaRepeatMode.values.length];
    state = state.copyWith(repeat: nextMode);
    await _player?.setLoopMode(_toLoopMode(nextMode));
  }

  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.25, 2.5);
    state = state.copyWith(speed: clamped);
    await _player?.setSpeed(clamped);
  }

  Future<void> setEqualizerEnabled(bool enabled) async {
    state = state.copyWith(equalizerEnabled: enabled);
    await _equalizer?.setEnabled(enabled);
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    final updated = MediaQueueEngine.reorderQueue(
      state.queue,
      state.currentIndex,
      oldIndex,
      newIndex,
    );
    state = state.copyWith(
      queue: updated.items,
      currentIndex: updated.currentIndex,
    );
    try {
      await _player?.moveAudioSource(oldIndex, newIndex);
    } catch (_) {}
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= state.queue.length) return;
    final list = List<MediaQueueItem>.of(state.queue)..removeAt(index);
    var cur = state.currentIndex;
    if (index < cur) cur--;
    if (list.isEmpty) {
      await stopAndClear();
      return;
    }
    state = state.copyWith(
      queue: list,
      currentIndex: cur.clamp(0, list.length - 1),
    );
    try {
      await _player?.removeAudioSourceAt(index);
    } catch (_) {}
  }

  void setSleepTimer(Duration? duration) {
    _sleepCountdownTimer?.cancel();
    if (duration == null || duration <= Duration.zero) {
      state = state.copyWith(clearSleepTimer: true);
      return;
    }
    state = state.copyWith(sleepTimerRemaining: duration);
    _sleepCountdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      final rem = state.sleepTimerRemaining;
      if (rem == null || rem <= const Duration(seconds: 1)) {
        t.cancel();
        state = state.copyWith(clearSleepTimer: true);
        pause();
      } else {
        state = state.copyWith(
          sleepTimerRemaining: rem - const Duration(seconds: 1),
        );
      }
    });
  }

  Future<void> stopAndClear() async {
    _sleepCountdownTimer?.cancel();
    await _saveResumeState();
    await _player?.stop();
    state = const NexoraAudioState();
    if (NexoraMediaBridge.isAndroid) {
      try {
        await NexoraMediaBridge._ch.invokeMethod<bool>('stopMediaSession');
      } catch (_) {}
    }
  }

  Future<void> _refreshArtworkAndNotification() async {
    final track = state.activeTrack;
    if (track == null) return;
    final art = await NexoraMediaBridge.loadAudioAlbumArt(
      albumId: track.albumId,
      path: track.path,
    );
    state = state.copyWith(activeArtBytes: art, clearArt: art == null);
    await _pushMediaSessionUpdate();
  }

  Future<void> _pushMediaSessionUpdate() async {
    final track = state.activeTrack;
    if (track == null || !NexoraMediaBridge.isAndroid) return;
    try {
      await NexoraMediaBridge._ch.invokeMethod<bool>('updateMediaSession', {
        'title': track.name,
        'artist': track.artist,
        'album': track.album,
        'durationMs': state.duration.inMilliseconds,
        'positionMs': state.position.inMilliseconds,
        'isPlaying': state.isPlaying,
        'artBytes': state.activeArtBytes,
      });
    } catch (_) {}
  }

  Future<void> _saveResumeState() async {
    final track = state.activeTrack;
    if (track == null) return;
    try {
      final db = ref.read(appDatabaseProvider);
      await db.into(db.mediaPlaybackStates).insertOnConflictUpdate(
            MediaPlaybackStatesCompanion.insert(
              uri: track.stableId,
              title: track.name,
              positionMs: Value(state.position.inMilliseconds),
              durationMs: Value(state.duration.inMilliseconds),
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    } catch (_) {}
  }

  LoopMode _toLoopMode(MediaRepeatMode mode) => switch (mode) {
        MediaRepeatMode.off => LoopMode.off,
        MediaRepeatMode.all => LoopMode.all,
        MediaRepeatMode.one => LoopMode.one,
      };
}

/// Persistent Material 3 mini audio bar shown above bottom navigation across app.
class NexoraMiniPlayerBar extends ConsumerWidget {
  const NexoraMiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(nexoraAudioProvider);
    final track = audio.activeTrack;
    if (track == null) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final ctrl = ref.read(nexoraAudioProvider.notifier);
    final progress = audio.duration.inMilliseconds > 0
        ? (audio.position.inMilliseconds / audio.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    return Material(
      color: cs.surfaceContainerHigh,
      elevation: 2,
      child: InkWell(
        onTap: () => context.push('/tools/media'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(value: progress, minHeight: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: audio.activeArtBytes != null
                        ? Image.memory(
                            audio.activeArtBytes!,
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 38,
                            height: 38,
                            color: cs.primaryContainer,
                            child: Icon(
                              Icons.music_note_rounded,
                              color: cs.onPrimaryContainer,
                              size: 20,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        if (track.artist.isNotEmpty)
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: audio.isPlaying ? 'Pause' : 'Play',
                    onPressed: ctrl.togglePlayPause,
                    icon: Icon(
                      audio.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next track',
                    onPressed: ctrl.next,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                  IconButton(
                    tooltip: 'Close mini player',
                    onPressed: ctrl.stopAndClear,
                    icon: const Icon(Icons.close_rounded, size: 18),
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
