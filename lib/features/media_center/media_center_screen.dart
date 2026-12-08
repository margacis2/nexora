import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

class MediaQueueItem {
  const MediaQueueItem({
    required this.name,
    required this.path,
    required this.isVideo,
  });

  final String name;
  final String path;
  final bool isVideo;

  Map<String, Object> toJson() => {
        'name': name,
        'path': path,
        'isVideo': isVideo,
      };

  static MediaQueueItem fromJson(Map<String, dynamic> m) => MediaQueueItem(
        name: (m['name'] as String?) ?? 'Track',
        path: (m['path'] as String?) ?? '',
        isVideo: (m['isVideo'] as bool?) ?? false,
      );
}

/// Media Center built on Android Media3/ExoPlayer via `just_audio` (audio) and
/// `video_player` (video) with queue, playlists, speed, repeat/shuffle,
/// SRT/WebVTT subtitles, audio track selection, resume playback, and PiP.
class MediaCenterScreen extends ConsumerStatefulWidget {
  const MediaCenterScreen({super.key});

  @override
  ConsumerState<MediaCenterScreen> createState() => _MediaCenterScreenState();
}

class _MediaCenterScreenState extends ConsumerState<MediaCenterScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  VideoPlayerController? _videoController;
  List<VideoAudioTrack> _videoAudioTracks = const [];

  final List<MediaQueueItem> _queue = [];
  int _currentIndex = -1;

  bool _shuffle = false;
  LoopMode _loopMode = LoopMode.off;
  double _speed = 1.0;
  double _volume = 1.0;
  bool _landscapeMode = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _playing = false;
  String? _statusNotice;
  Timer? _resumeSaver;

  static const _audioExts = {'mp3', 'aac', 'wav', 'flac', 'ogg', 'm4a', 'opus'};
  static const _videoExts = {'mp4', 'mkv', 'webm', 'avi', 'mov', '3gp'};

  @override
  void initState() {
    super.initState();
    _initAudioSession();
    _audioPlayer.positionStream.listen((pos) {
      if (mounted && _activeItem?.isVideo == false) {
        setState(() => _position = pos);
      }
    });
    _audioPlayer.durationStream.listen((dur) {
      if (mounted && dur != null && _activeItem?.isVideo == false) {
        setState(() => _duration = dur);
      }
    });
    _audioPlayer.playerStateStream.listen((state) {
      if (mounted && _activeItem?.isVideo == false) {
        setState(() => _playing = state.playing);
      }
      if (state.processingState == ProcessingState.completed) {
        _handleTrackCompleted();
      }
    });
    _resumeSaver = Timer.periodic(const Duration(seconds: 5), (_) {
      _saveResumeState();
    });
  }

  @override
  void dispose() {
    _resumeSaver?.cancel();
    _saveResumeState();
    _audioPlayer.dispose();
    _videoController?.dispose();
    if (_landscapeMode) {
      SystemChrome.setPreferredOrientations(const []);
    }
    super.dispose();
  }

  MediaQueueItem? get _activeItem =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}
  }

  Future<void> _pickMediaFiles() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Add audio or video files',
      type: FileType.custom,
      allowedExtensions: [..._audioExts, ..._videoExts],
    );
    if (picked.isEmpty) return;

    final added = <MediaQueueItem>[];
    for (final file in picked) {
      var path = file.path;
      if (path == null) {
        final tmp = await getTemporaryDirectory();
        final target = File(p.join(tmp.path, file.name));
        await target.writeAsBytes(await file.readAsBytes(), flush: true);
        path = target.path;
      }
      final ext = (file.extension ?? '').toLowerCase();
      final isVideo = _videoExts.contains(ext);
      added.add(MediaQueueItem(name: file.name, path: path, isVideo: isVideo));
    }

    setState(() => _queue.addAll(added));
    if (_currentIndex == -1 && _queue.isNotEmpty) {
      await _playIndex(0);
    }
  }

  Future<void> _playIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await _saveResumeState();
    await _audioPlayer.stop();
    await _videoController?.dispose();
    _videoController = null;
    _videoAudioTracks = const [];

    final item = _queue[index];
    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
      _duration = Duration.zero;
      _statusNotice = null;
    });

    final db = ref.read(appDatabaseProvider);
    final savedState = await (db.select(db.mediaPlaybackStates)
          ..where((t) => t.uri.equals(item.path)))
        .getSingleOrNull();
    final resumePos = savedState != null && savedState.positionMs > 1500
        ? Duration(milliseconds: savedState.positionMs)
        : Duration.zero;

    try {
      if (item.isVideo) {
        final vc = VideoPlayerController.file(File(item.path));
        await vc.initialize();
        await vc.setPlaybackSpeed(_speed);
        await vc.setVolume(_volume);
        await vc.setLooping(_loopMode == LoopMode.one);
        if (resumePos > Duration.zero && resumePos < vc.value.duration) {
          await vc.seekTo(resumePos);
        }
        vc.addListener(() {
          if (!mounted) return;
          final v = vc.value;
          setState(() {
            _position = v.position;
            _duration = v.duration;
            _playing = v.isPlaying;
          });
          if (v.isInitialized &&
              v.duration > Duration.zero &&
              v.position >= v.duration &&
              !v.isLooping) {
            _handleTrackCompleted();
          }
        });
        List<VideoAudioTrack> tracks = const [];
        if (vc.isAudioTrackSupportAvailable()) {
          tracks = await vc.getAudioTracks();
        }
        await vc.play();
        if (mounted) {
          setState(() {
            _videoController = vc;
            _videoAudioTracks = tracks;
          });
        }
      } else {
        final dur = await _audioPlayer.setFilePath(item.path);
        await _audioPlayer.setSpeed(_speed);
        await _audioPlayer.setVolume(_volume);
        await _audioPlayer.setLoopMode(_loopMode);
        if (resumePos > Duration.zero && (dur == null || resumePos < dur)) {
          await _audioPlayer.seek(resumePos);
        }
        await _audioPlayer.play();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusNotice =
              'Playback error (unsupported container/codec or missing native decoder): $e';
        });
      }
    }
  }

  Future<void> _saveResumeState() async {
    final item = _activeItem;
    if (item == null || !mounted) return;
    final db = ref.read(appDatabaseProvider);
    await db.into(db.mediaPlaybackStates).insertOnConflictUpdate(
      MediaPlaybackStatesCompanion.insert(
        uri: item.path,
        title: item.name,
        positionMs: Value(_position.inMilliseconds),
        durationMs: Value(_duration.inMilliseconds),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  void _handleTrackCompleted() {
    if (_queue.isEmpty) return;
    if (_loopMode == LoopMode.one) {
      _playIndex(_currentIndex);
      return;
    }
    if (_currentIndex + 1 < _queue.length) {
      _playIndex(_currentIndex + 1);
    } else if (_loopMode == LoopMode.all) {
      _playIndex(0);
    }
  }

  Future<void> _togglePlayPause() async {
    final item = _activeItem;
    if (item == null) return;
    if (item.isVideo && _videoController != null) {
      if (_videoController!.value.isPlaying) {
        await _videoController!.pause();
      } else {
        await _videoController!.play();
      }
    } else {
      if (_audioPlayer.playing) {
        await _audioPlayer.pause();
      } else {
        await _audioPlayer.play();
      }
    }
  }

  Future<void> _seekTo(Duration pos) async {
    final item = _activeItem;
    if (item == null) return;
    if (item.isVideo && _videoController != null) {
      await _videoController!.seekTo(pos);
    } else {
      await _audioPlayer.seek(pos);
    }
  }

  Future<void> _loadSubtitleFile() async {
    final vc = _videoController;
    if (vc == null) return;
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select SRT or WebVTT subtitle file',
      type: FileType.custom,
      allowedExtensions: const ['srt', 'vtt'],
    );
    if (picked == null) return;
    final content = utf8.decode(await picked.readAsBytes(), allowMalformed: true);
    final isVtt = (picked.extension ?? '').toLowerCase() == 'vtt';
    await vc.setClosedCaptionFile(
      Future.value(
        isVtt ? WebVTTCaptionFile(content) : SubRipCaptionFile(content),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Loaded subtitles: ${picked.name}')),
      );
    }
  }

  Future<void> _savePlaylist() async {
    if (_queue.isEmpty) return;
    final ctrl = TextEditingController(text: 'My Playlist');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Queue as Playlist'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Playlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;

    await ref.read(appDatabaseProvider).into(
          ref.read(appDatabaseProvider).mediaPlaylists,
        ).insert(
          MediaPlaylistsCompanion.insert(
            name: name,
            itemsJson: Value(
              jsonEncode(_queue.map((e) => e.toJson()).toList()),
            ),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final playlistsStream = db.select(db.mediaPlaylists).watch();
    final item = _activeItem;
    final vc = _videoController;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Center'),
        actions: [
          IconButton(
            tooltip: 'Add local audio/video',
            onPressed: _pickMediaFiles,
            icon: const Icon(Icons.library_add_outlined),
          ),
          IconButton(
            tooltip: 'Save playlist',
            onPressed: _queue.isEmpty ? null : _savePlaylist,
            icon: const Icon(Icons.playlist_add_check_rounded),
          ),
          if (vc != null && !kIsWeb && Platform.isAndroid)
            IconButton(
              tooltip: 'Picture-in-Picture',
              onPressed: () => ref
                  .read(androidPlatformBridgeProvider)
                  .enterPictureInPicture(),
              icon: const Icon(Icons.picture_in_picture_alt_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsivePageContainer(
          child: ListView(
            padding: const EdgeInsets.only(bottom: NexoraTokens.spaceXl),
            children: [
              const SizedBox(height: 8),
              if (item == null)
                NexoraEmptyState(
                  icon: Icons.play_circle_outline_rounded,
                  title: 'Local Audio & Video Player',
                  message:
                      'Powered by Android Media3 / ExoPlayer (zero libVLC bloat). '
                      'Supports MP3, AAC, WAV, FLAC, OGG, M4A, MP4, WebM, and MKV where hardware/OS codecs allow.',
                  actionLabel: 'Pick Media Files',
                  onAction: _pickMediaFiles,
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(NexoraTokens.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.isVideo && vc != null && vc.value.isInitialized)
                          AspectRatio(
                            aspectRatio: vc.value.aspectRatio,
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                VideoPlayer(vc),
                                ClosedCaption(text: vc.value.caption.text),
                              ],
                            ),
                          )
                        else
                          Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  item.isVideo
                                      ? Icons.movie_outlined
                                      : Icons.music_note_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        if (_statusNotice != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _statusNotice!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Slider(
                          value: _position.inMilliseconds
                              .clamp(0, _duration.inMilliseconds.clamp(1, 999999999))
                              .toDouble(),
                          max: _duration.inMilliseconds
                              .clamp(1, 999999999)
                              .toDouble(),
                          onChanged: (v) =>
                              _seekTo(Duration(milliseconds: v.round())),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_fmtDuration(_position)),
                            Text(_fmtDuration(_duration)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            IconButton(
                              tooltip: 'Shuffle',
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: _shuffle
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                              onPressed: () {
                                setState(() => _shuffle = !_shuffle);
                                _audioPlayer.setShuffleModeEnabled(_shuffle);
                              },
                            ),
                            IconButton(
                              tooltip: 'Previous',
                              icon: const Icon(Icons.skip_previous_rounded),
                              onPressed: _currentIndex > 0
                                  ? () => _playIndex(_currentIndex - 1)
                                  : null,
                            ),
                            FilledButton.tonal(
                              onPressed: _togglePlayPause,
                              child: Icon(
                                _playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Next',
                              icon: const Icon(Icons.skip_next_rounded),
                              onPressed: _currentIndex + 1 < _queue.length
                                  ? () => _playIndex(_currentIndex + 1)
                                  : null,
                            ),
                            IconButton(
                              tooltip: 'Repeat mode',
                              icon: Icon(
                                _loopMode == LoopMode.one
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: _loopMode != LoopMode.off
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                              onPressed: () {
                                final next = LoopMode.values[
                                    (_loopMode.index + 1) % LoopMode.values.length];
                                setState(() => _loopMode = next);
                                _audioPlayer.setLoopMode(next);
                                vc?.setLooping(next == LoopMode.one);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              label: Text('Speed ${_speed}x'),
                              onPressed: () {
                                const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
                                final next = speeds[
                                    (speeds.indexOf(_speed) + 1) % speeds.length];
                                setState(() => _speed = next);
                                _audioPlayer.setSpeed(next);
                                vc?.setPlaybackSpeed(next);
                              },
                            ),
                            if (item.isVideo) ...[
                              ActionChip(
                                label: const Text('Subtitles'),
                                onPressed: _loadSubtitleFile,
                              ),
                              ActionChip(
                                label: Text(
                                  _landscapeMode ? 'Portrait' : 'Landscape',
                                ),
                                onPressed: () {
                                  final next = !_landscapeMode;
                                  setState(() => _landscapeMode = next);
                                  SystemChrome.setPreferredOrientations(
                                    next
                                        ? const [
                                            DeviceOrientation.landscapeLeft,
                                            DeviceOrientation.landscapeRight,
                                          ]
                                        : const [],
                                  );
                                },
                              ),
                            ],
                            if (_videoAudioTracks.isNotEmpty)
                              PopupMenuButton<String>(
                                child: const Chip(label: Text('Audio Track')),
                                onSelected: (id) => vc?.selectAudioTrack(id),
                                itemBuilder: (_) => [
                                  for (final t in _videoAudioTracks)
                                    PopupMenuItem(
                                      value: t.id,
                                      child: Text(
                                        '${t.label ?? t.language ?? t.id}${t.isSelected ? ' ✓' : ''}',
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.volume_up_outlined, size: 18),
                            Expanded(
                              child: Slider(
                                value: _volume,
                                onChanged: (v) {
                                  setState(() => _volume = v);
                                  _audioPlayer.setVolume(v);
                                  vc?.setVolume(v);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: NexoraTokens.spaceMd),
              NexoraSectionHeader(
                title: 'Queue (${_queue.length})',
                actionLabel: 'Add Files',
                onAction: _pickMediaFiles,
              ),
              const SizedBox(height: 6),
              if (_queue.isNotEmpty)
                Card(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _queue.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final q = _queue[i];
                      return ListTile(
                        leading: Icon(
                          q.isVideo
                              ? Icons.movie_outlined
                              : Icons.audiotrack_outlined,
                          color: i == _currentIndex
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(q.name),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _queue.removeAt(i)),
                        ),
                        onTap: () => _playIndex(i),
                      );
                    },
                  ),
                ),
              const SizedBox(height: NexoraTokens.spaceMd),
              const NexoraSectionHeader(title: 'Saved Playlists'),
              const SizedBox(height: 6),
              StreamBuilder<List<MediaPlaylist>>(
                stream: playlistsStream,
                builder: (context, snap) {
                  final lists = snap.data ?? const [];
                  if (lists.isEmpty) {
                    return const Text('No saved playlists yet.');
                  }
                  return Card(
                    child: Column(
                      children: [
                        for (final pl in lists)
                          ListTile(
                            leading: const Icon(Icons.queue_music_rounded),
                            title: Text(pl.name),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => (db.delete(db.mediaPlaylists)
                                    ..where((t) => t.id.equals(pl.id)))
                                  .go(),
                            ),
                            onTap: () {
                              final raw = jsonDecode(pl.itemsJson) as List<dynamic>;
                              setState(() {
                                _queue
                                  ..clear()
                                  ..addAll(
                                    raw
                                        .whereType<Map<String, dynamic>>()
                                        .map(MediaQueueItem.fromJson),
                                  );
                              });
                              if (_queue.isNotEmpty) _playIndex(0);
                            },
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
