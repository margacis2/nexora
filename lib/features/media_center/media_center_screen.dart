import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/storage/storage_permission_service.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'media_queue_logic.dart';
import 'nexora_audio_controller.dart';
import 'video_player_screen.dart';

enum _MediaSortBy {
  date('Recent'),
  name('Name'),
  duration('Duration'),
  size('Size');

  const _MediaSortBy(this.label);
  final String label;
}

enum _MusicSubTab {
  songs('Songs'),
  albums('Albums'),
  artists('Artists'),
  playlists('Playlists'),
  favorites('Favorites');

  const _MusicSubTab(this.label);
  final String label;
}

/// Unified Media Center separated into Videos (All + Folders) and Music
/// (Songs, Albums, Artists, Playlists, Favorites), backed by Drift media index,
/// gapless AudioPlayer + Android Equalizer, MediaSession controls, and Media3 Video.
class MediaCenterScreen extends ConsumerStatefulWidget {
  const MediaCenterScreen({super.key});

  @override
  ConsumerState<MediaCenterScreen> createState() => _MediaCenterScreenState();
}

class _MediaCenterScreenState extends ConsumerState<MediaCenterScreen> {
  static const _audioExts = {'mp3', 'aac', 'wav', 'flac', 'ogg', 'm4a', 'opus'};
  static const _videoExts = {'mp4', 'mkv', 'webm', 'avi', 'mov', '3gp'};

  late final AppDatabase _db;
  late final StoragePermissionService _storage;

  int _mainTab = 0; // 0 = Videos, 1 = Music
  bool _videoFolderMode = false;
  String? _selectedVideoFolderId;
  _MusicSubTab _musicSubTab = _MusicSubTab.songs;
  _MediaSortBy _sortBy = _MediaSortBy.date;
  String _searchQuery = '';
  bool _scanning = false;
  bool _permissionGranted = true;

  final Map<String, Uint8List> _thumbCache = {};
  final Set<String> _thumbLoading = {};

  @override
  void initState() {
    super.initState();
    _db = ref.read(appDatabaseProvider);
    _storage = ref.read(storagePermissionServiceProvider);
    scheduleMicrotask(_scanLibrary);
  }

  Future<void> _scanLibrary() async {
    if (!_storage.isAndroid) return;
    if (mounted) setState(() => _scanning = true);
    try {
      final perms =
          await _storage.requestMediaPermissions(video: true, audio: true);
      final granted = perms.values.any((v) => v);
      if (mounted) _permissionGranted = granted;

      final videos = await NexoraMediaBridge.queryVideos();
      final videoCompanions = videos.map((m) {
        return MediaLibraryItemsCompanion.insert(
          uri: (m['uri'] as String?) ?? (m['path'] as String? ?? ''),
          path: (m['path'] as String?) ?? '',
          kind: 'video',
          title: (m['name'] as String?) ?? 'Video',
          folderId: Value((m['folderId'] as String?) ?? 'default'),
          folderName: Value((m['folderName'] as String?) ?? 'Videos'),
          durationMs: Value((m['durationMs'] as num?)?.toInt() ?? 0),
          sizeBytes: Value((m['sizeBytes'] as num?)?.toInt() ?? 0),
          width: Value((m['width'] as num?)?.toInt() ?? 0),
          height: Value((m['height'] as num?)?.toInt() ?? 0),
          modifiedAt: DateTime.fromMillisecondsSinceEpoch(
            (m['modifiedMs'] as num?)?.toInt() ?? 0,
          ).toUtc(),
          indexedAt: DateTime.now().toUtc(),
        );
      }).toList(growable: false);
      await _db.syncMediaLibraryKind('video', videoCompanions);

      final audio = await NexoraMediaBridge.queryAudio();
      final audioCompanions = audio.map((m) {
        return MediaLibraryItemsCompanion.insert(
          uri: (m['uri'] as String?) ?? (m['path'] as String? ?? ''),
          path: (m['path'] as String?) ?? '',
          kind: 'audio',
          title: (m['title'] as String?) ?? 'Track',
          artist: Value((m['artist'] as String?) ?? 'Unknown Artist'),
          album: Value((m['album'] as String?) ?? 'Unknown Album'),
          albumId: Value((m['albumId'] as String?) ?? ''),
          trackNumber: Value((m['track'] as num?)?.toInt() ?? 0),
          durationMs: Value((m['durationMs'] as num?)?.toInt() ?? 0),
          sizeBytes: Value((m['sizeBytes'] as num?)?.toInt() ?? 0),
          modifiedAt: DateTime.fromMillisecondsSinceEpoch(
            (m['modifiedMs'] as num?)?.toInt() ?? 0,
          ).toUtc(),
          indexedAt: DateTime.now().toUtc(),
        );
      }).toList(growable: false);
      await _db.syncMediaLibraryKind('audio', audioCompanions);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _ensureVideoThumb(MediaLibraryItem item) async {
    final key = 'v:${item.uri}';
    if (_thumbCache.containsKey(key) || _thumbLoading.contains(key)) return;
    _thumbLoading.add(key);
    try {
      final bytes = await NexoraMediaBridge.loadVideoThumbnail(
        contentUri: item.uri,
        path: item.path,
      );
      if (bytes != null && bytes.isNotEmpty && mounted) {
        if (_thumbCache.length >= 160) {
          _thumbCache.remove(_thumbCache.keys.first);
        }
        setState(() => _thumbCache[key] = bytes);
      }
    } finally {
      _thumbLoading.remove(key);
    }
  }

  Future<void> _ensureAlbumArt(MediaLibraryItem item) async {
    final key = 'a:${item.albumId.isNotEmpty ? item.albumId : item.uri}';
    if (_thumbCache.containsKey(key) || _thumbLoading.contains(key)) return;
    _thumbLoading.add(key);
    try {
      final bytes = await NexoraMediaBridge.loadAudioAlbumArt(
        albumId: item.albumId,
        path: item.path,
      );
      if (bytes != null && bytes.isNotEmpty && mounted) {
        if (_thumbCache.length >= 160) {
          _thumbCache.remove(_thumbCache.keys.first);
        }
        setState(() => _thumbCache[key] = bytes);
      }
    } finally {
      _thumbLoading.remove(key);
    }
  }

  Future<void> _pickManualFiles() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Open local audio or video files',
      type: FileType.custom,
      allowedExtensions: [..._audioExts, ..._videoExts],
    );
    if (picked.isEmpty) return;

    final audioQueue = <MediaQueueItem>[];
    final videoQueue = <MediaQueueItem>[];
    for (final file in picked) {
      var path = file.path;
      if (path == null) {
        final tmp = await getTemporaryDirectory();
        final target = File(p.join(tmp.path, file.name));
        await target.writeAsBytes(await file.readAsBytes(), flush: true);
        path = target.path;
      }
      final ext = (file.extension ?? '').toLowerCase();
      final isVid = _videoExts.contains(ext);
      final q = MediaQueueItem(name: file.name, path: path, isVideo: isVid);
      if (isVid) {
        videoQueue.add(q);
      } else {
        audioQueue.add(q);
      }
    }

    if (videoQueue.isNotEmpty && mounted) {
      await _openVideoPlayer(videoQueue, 0);
    } else if (audioQueue.isNotEmpty) {
      await ref.read(nexoraAudioProvider.notifier).playQueue(audioQueue);
      if (mounted) _openNowPlayingSheet();
    }
  }

  Future<void> _openVideoPlayer(List<MediaQueueItem> items, int index) async {
    await ref.read(nexoraAudioProvider.notifier).pause();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            VideoPlayerFullScreen(playlist: items, initialIndex: index),
      ),
    );
  }

  MediaQueueItem _toQueueItem(MediaLibraryItem item) => MediaQueueItem(
        name: item.title,
        path: item.path,
        isVideo: item.kind == 'video',
        uri: item.uri,
        artist: item.artist,
        album: item.album,
        albumId: item.albumId,
        folderId: item.folderId,
        folderName: item.folderName,
        durationMs: item.durationMs,
      );

  List<MediaLibraryItem> _filterAndSort(List<MediaLibraryItem> items) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = items.where((i) {
      if (q.isEmpty) return true;
      return i.title.toLowerCase().contains(q) ||
          i.artist.toLowerCase().contains(q) ||
          i.album.toLowerCase().contains(q) ||
          i.folderName.toLowerCase().contains(q);
    }).toList();

    filtered.sort((a, b) => switch (_sortBy) {
          _MediaSortBy.date => b.modifiedAt.compareTo(a.modifiedAt),
          _MediaSortBy.name =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          _MediaSortBy.duration => b.durationMs.compareTo(a.durationMs),
          _MediaSortBy.size => b.sizeBytes.compareTo(a.sizeBytes),
        });
    return filtered;
  }

  String _fmtMs(int ms) {
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  Future<void> _saveCurrentAudioQueueAsPlaylist() async {
    final queue = ref.read(nexoraAudioProvider).queue;
    if (queue.isEmpty) return;
    final ctrl = TextEditingController(text: 'Mix Playlist');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Audio Queue'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Playlist name',
            border: OutlineInputBorder(),
          ),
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
    if (name != null && name.isNotEmpty) {
      await _db.into(_db.mediaPlaylists).insert(
            MediaPlaylistsCompanion.insert(
              name: name,
              itemsJson: Value(jsonEncode(queue.map((e) => e.toJson()).toList())),
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    }
  }

  Future<void> _openEqualizerSheet() async {
    final controller = ref.read(nexoraAudioProvider.notifier);
    final eq = controller.equalizer;
    if (eq == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Android Equalizer initializes when playing audio on an Android device.',
          ),
        ),
      );
      return;
    }

    AndroidEqualizerParameters? params;
    try {
      params = await eq.parameters.timeout(const Duration(seconds: 2));
    } catch (_) {}

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final audioState = ref.watch(nexoraAudioProvider);
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Android Hardware Equalizer'),
                  value: audioState.equalizerEnabled,
                  onChanged: controller.setEqualizerEnabled,
                ),
                if (params == null)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Start an audio track first to load AudioSession equalizer bands.',
                    ),
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Flat'),
                        onPressed: () {
                          for (final b in params!.bands) {
                            b.setGain(0);
                          }
                        },
                      ),
                      ActionChip(
                        label: const Text('Bass Boost'),
                        onPressed: () {
                          for (var i = 0; i < params!.bands.length; i++) {
                            params.bands[i].setGain(i == 0 ? 4.0 : 0.0);
                          }
                        },
                      ),
                      ActionChip(
                        label: const Text('Vocal'),
                        onPressed: () {
                          for (var i = 0; i < params!.bands.length; i++) {
                            final mid = (i == 1 || i == 2) ? 3.0 : -1.0;
                            params.bands[i].setGain(mid);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final band in params.bands)
                    StreamBuilder<double>(
                      stream: band.gainStream,
                      initialData: band.gain,
                      builder: (_, snap) {
                        final g = (snap.data ?? band.gain)
                            .clamp(params!.minDecibels, params.maxDecibels);
                        return Row(
                          children: [
                            SizedBox(
                              width: 58,
                              child: Text(
                                '${band.centerFrequency.round()}Hz',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                min: params.minDecibels,
                                max: params.maxDecibels,
                                value: g,
                                onChanged: audioState.equalizerEnabled
                                    ? (v) => band.setGain(v)
                                    : null,
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                '${g.toStringAsFixed(1)}dB',
                                style: Theme.of(ctx).textTheme.labelSmall,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _openNowPlayingSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final audio = ref.watch(nexoraAudioProvider);
          final ctrl = ref.read(nexoraAudioProvider.notifier);
          final track = audio.activeTrack;
          final cs = Theme.of(ctx).colorScheme;
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.86,
            maxChildSize: 0.96,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (track == null)
                  const NexoraEmptyState(
                    icon: Icons.music_note_outlined,
                    title: 'Nothing Playing',
                    message: 'Select any song, album, or playlist to start playback.',
                  )
                else ...[
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: audio.activeArtBytes != null
                          ? Image.memory(
                              audio.activeArtBytes!,
                              width: 180,
                              height: 180,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 180,
                              height: 180,
                              color: cs.primaryContainer,
                              child: Icon(
                                Icons.album_rounded,
                                size: 72,
                                color: cs.onPrimaryContainer,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    track.name,
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  Text(
                    '${track.artist.isEmpty ? "Unknown Artist" : track.artist}${track.album.isEmpty ? "" : " • ${track.album}"}',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  if (audio.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      audio.errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.error),
                    ),
                  ],
                  Slider(
                    value: audio.position.inMilliseconds
                        .clamp(0, audio.duration.inMilliseconds.clamp(1, 999999999))
                        .toDouble(),
                    max: audio.duration.inMilliseconds
                        .clamp(1, 999999999)
                        .toDouble(),
                    onChanged: (v) =>
                        ctrl.seek(Duration(milliseconds: v.round())),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmtMs(audio.position.inMilliseconds)),
                      Text(_fmtMs(audio.duration.inMilliseconds)),
                    ],
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: 'Shuffle',
                        onPressed: ctrl.toggleShuffle,
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: audio.shuffle ? cs.primary : null,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Previous',
                        onPressed: ctrl.previous,
                        icon: const Icon(Icons.skip_previous_rounded, size: 32),
                      ),
                      FilledButton(
                        onPressed: ctrl.togglePlayPause,
                        child: Icon(
                          audio.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 32,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        onPressed: ctrl.next,
                        icon: const Icon(Icons.skip_next_rounded, size: 32),
                      ),
                      IconButton(
                        tooltip: audio.repeat.label,
                        onPressed: ctrl.cycleRepeat,
                        icon: Icon(
                          audio.repeat == MediaRepeatMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          color: audio.repeat != MediaRepeatMode.off
                              ? cs.primary
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.equalizer_rounded, size: 16),
                        label: const Text('Equalizer'),
                        onPressed: _openEqualizerSheet,
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.speed_rounded, size: 16),
                        label: Text('${audio.speed}x'),
                        onPressed: () {
                          const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
                          final next = speeds[
                              (speeds.indexOf(audio.speed) + 1) % speeds.length];
                          ctrl.setSpeed(next);
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.bedtime_outlined, size: 16),
                        label: Text(
                          audio.sleepTimerRemaining == null
                              ? 'Sleep'
                              : _fmtMs(audio.sleepTimerRemaining!.inMilliseconds),
                        ),
                        onPressed: () {
                          ctrl.setSleepTimer(
                            audio.sleepTimerRemaining == null
                                ? const Duration(minutes: 20)
                                : null,
                          );
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.playlist_add_rounded, size: 16),
                        label: const Text('Save Playlist'),
                        onPressed: _saveCurrentAudioQueueAsPlaylist,
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(
                    'Playing Queue (${audio.queue.length}) — drag to reorder',
                    style: Theme.of(ctx).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: audio.queue.length,
                    onReorderItem: ctrl.reorderQueue,
                    itemBuilder: (_, i) {
                      final qItem = audio.queue[i];
                      final isCur = i == audio.currentIndex;
                      return ListTile(
                        key: ValueKey('aud_q_${qItem.stableId}_$i'),
                        leading: ReorderableDragStartListener(
                          index: i,
                          child: const Icon(Icons.drag_handle_rounded),
                        ),
                        title: Text(
                          qItem.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight:
                                isCur ? FontWeight.w700 : FontWeight.w400,
                            color: isCur ? cs.primary : null,
                          ),
                        ),
                        subtitle: qItem.artist.isEmpty
                            ? null
                            : Text(
                                qItem.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => ctrl.removeFromQueue(i),
                        ),
                        onTap: () => ctrl.playAt(i),
                      );
                    },
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final audioState = ref.watch(nexoraAudioProvider);
    final hasInternalBack =
        _selectedVideoFolderId != null || _searchQuery.isNotEmpty;

    return PopScope(
      canPop: !hasInternalBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selectedVideoFolderId != null) {
          setState(() => _selectedVideoFolderId = null);
        } else if (_searchQuery.isNotEmpty) {
          setState(() => _searchQuery = '');
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text(
          'Media Center',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (audioState.activeTrack != null)
            IconButton(
              tooltip: 'Now Playing & Queue',
              onPressed: _openNowPlayingSheet,
              icon: const Icon(Icons.queue_music_rounded),
            ),
          IconButton(
            tooltip: 'Open local file',
            onPressed: _pickManualFiles,
            icon: const Icon(Icons.folder_open_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Media options',
            onSelected: (v) {
              if (v == 'rescan') {
                if (!_scanning) _scanLibrary();
                return;
              }
              for (final s in _MediaSortBy.values) {
                if (s.name == v) setState(() => _sortBy = s);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'rescan',
                child: Text('Rescan MediaStore'),
              ),
              const PopupMenuDivider(),
              for (final s in _MediaSortBy.values)
                PopupMenuItem(
                  value: s.name,
                  child: Text(
                    'Sort by ${s.label}${_sortBy == s ? ' ✓' : ''}',
                  ),
                ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.ondemand_video_rounded, size: 18),
                    label: Text('Videos'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.library_music_rounded, size: 18),
                    label: Text('Music'),
                  ),
                ],
                selected: {_mainTab},
                onSelectionChanged: (sel) => setState(() => _mainTab = sel.first),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: _mainTab == 0
                      ? 'Search videos or folders…'
                      : 'Search songs, albums, artists…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (!_permissionGranted && _storage.isAndroid)
              MaterialBanner(
                backgroundColor: cs.secondaryContainer,
                content: const Text(
                  'Grant video & audio permissions to index device media locally.',
                ),
                actions: [
                  FilledButton(
                    onPressed: _scanLibrary,
                    child: const Text('Grant Access'),
                  ),
                ],
              ),
            if (_scanning) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: _mainTab == 0 ? _buildVideosView(cs) : _buildMusicView(cs),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildVideosView(ColorScheme cs) {
    return StreamBuilder<List<MediaLibraryItem>>(
      stream: _db.watchMediaLibrary('video'),
      builder: (context, videoSnap) {
        return StreamBuilder<List<MediaPlaybackState>>(
          stream: _db.watchMediaPlaybackStates(),
          builder: (context, resumeSnap) {
            final allVideos = _filterAndSort(videoSnap.data ?? const []);
            final resumeMap = <String, MediaPlaybackState>{
              for (final r in resumeSnap.data ?? const <MediaPlaybackState>[])
                r.uri: r,
            };

            if (allVideos.isEmpty) {
              return Center(
                child: NexoraEmptyState(
                  icon: Icons.movie_creation_outlined,
                  title: 'No Videos Indexed',
                  message: _storage.isAndroid
                      ? 'Grant video permission or tap Rescan to index device videos via MediaStore.'
                      : 'MediaStore scans Android device storage automatically. Use Open File to test video files.',
                  actionLabel: 'Open Video File',
                  onAction: _pickManualFiles,
                ),
              );
            }

            if (_selectedVideoFolderId != null) {
              final folderVideos = allVideos
                  .where((v) => v.folderId == _selectedVideoFolderId)
                  .toList(growable: false);
              return Column(
                children: [
                  ListTile(
                    leading: const BackButton(),
                    title: Text(
                      folderVideos.isNotEmpty
                          ? folderVideos.first.folderName
                          : 'Folder',
                    ),
                    trailing: TextButton(
                      onPressed: () =>
                          setState(() => _selectedVideoFolderId = null),
                      child: const Text('All Folders'),
                    ),
                  ),
                  Expanded(child: _buildVideoGrid(folderVideos, resumeMap, cs)),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('All Videos'),
                        selected: !_videoFolderMode,
                        onSelected: (_) =>
                            setState(() => _videoFolderMode = false),
                      ),
                      ChoiceChip(
                        label: const Text('Folders'),
                        selected: _videoFolderMode,
                        onSelected: (_) =>
                            setState(() => _videoFolderMode = true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _videoFolderMode
                      ? _buildVideoFoldersList(allVideos)
                      : _buildVideoGrid(allVideos, resumeMap, cs),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildVideoFoldersList(List<MediaLibraryItem> allVideos) {
    final grouped = <String, List<MediaLibraryItem>>{};
    for (final v in allVideos) {
      grouped.putIfAbsent(v.folderId, () => []).add(v);
    }
    final keys = grouped.keys.toList();
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: keys.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, idx) {
        final list = grouped[keys[idx]]!;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(list.first.folderName),
            subtitle: Text('${list.length} video(s)'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => setState(() => _selectedVideoFolderId = keys[idx]),
          ),
        );
      },
    );
  }

  Widget _buildVideoGrid(
    List<MediaLibraryItem> videos,
    Map<String, MediaPlaybackState> resumeMap,
    ColorScheme cs,
  ) {
    final queue = videos.map(_toQueueItem).toList(growable: false);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 720
            ? 4
            : constraints.maxWidth >= 480
                ? 3
                : 2;
        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            childAspectRatio: 1.25,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: videos.length,
          itemBuilder: (_, idx) {
            final v = videos[idx];
            _ensureVideoThumb(v);
            final thumb = _thumbCache['v:${v.uri}'];
            final resume = resumeMap[v.uri] ?? resumeMap[v.path];
            final hasResume = resume != null &&
                resume.positionMs > 1500 &&
                v.durationMs > 0;
            final resumeFrac = hasResume
                ? (resume.positionMs / v.durationMs).clamp(0.0, 1.0)
                : 0.0;

            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openVideoPlayer(queue, idx),
              child: Ink(
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (thumb != null)
                        Image.memory(thumb, fit: BoxFit.cover)
                      else
                        Center(
                          child: Icon(
                            Icons.play_circle_outline_rounded,
                            size: 36,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: cs.scrim.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _fmtMs(v.durationMs),
                            style: TextStyle(color: cs.surface, fontSize: 10),
                          ),
                        ),
                      ),
                      if (hasResume)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Resume ${(resumeFrac * 100).round()}%',
                              style: TextStyle(
                                color: cs.onPrimary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (hasResume)
                              LinearProgressIndicator(
                                value: resumeFrac,
                                minHeight: 3,
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              color: cs.scrim.withValues(alpha: 0.6),
                              child: Text(
                                v.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: cs.surface,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMusicView(ColorScheme cs) {
    return StreamBuilder<List<MediaLibraryItem>>(
      stream: _db.watchMediaLibrary('audio'),
      builder: (context, snap) {
        final songs = _filterAndSort(snap.data ?? const []);
        return Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  for (var idx = 0; idx < _MusicSubTab.values.length; idx++) ...[
                    if (idx > 0) const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(_MusicSubTab.values[idx].label),
                      selected: _musicSubTab == _MusicSubTab.values[idx],
                      onSelected: (_) => setState(
                        () => _musicSubTab = _MusicSubTab.values[idx],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: switch (_musicSubTab) {
                _MusicSubTab.songs => _buildSongsList(songs, cs),
                _MusicSubTab.albums => _buildGroupedAudio(songs, byAlbum: true),
                _MusicSubTab.artists =>
                  _buildGroupedAudio(songs, byAlbum: false),
                _MusicSubTab.playlists => _buildSavedPlaylists(),
                _MusicSubTab.favorites => _buildSongsList(
                    songs.where((s) => s.isFavorite).toList(growable: false),
                    cs,
                  ),
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildSongsList(List<MediaLibraryItem> songs, ColorScheme cs) {
    if (songs.isEmpty) {
      return Center(
        child: NexoraEmptyState(
          icon: Icons.music_note_outlined,
          title: 'No Songs Found',
          message:
              'Grant audio permissions or open an MP3/FLAC/OGG/M4A file directly.',
          actionLabel: 'Open Audio File',
          onAction: _pickManualFiles,
        ),
      );
    }
    final queue = songs.map(_toQueueItem).toList(growable: false);
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: songs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (_, idx) {
        final s = songs[idx];
        _ensureAlbumArt(s);
        final artKey = 'a:${s.albumId.isNotEmpty ? s.albumId : s.uri}';
        final art = _thumbCache[artKey];
        return Card(
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: art != null
                  ? Image.memory(art, width: 44, height: 44, fit: BoxFit.cover)
                  : Container(
                      width: 44,
                      height: 44,
                      color: cs.primaryContainer,
                      child: Icon(
                        Icons.music_note_rounded,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
            ),
            title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '${s.artist} • ${_fmtMs(s.durationMs)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'Favorite',
              icon: Icon(
                s.isFavorite ? Icons.favorite_rounded : Icons.favorite_border,
                color: s.isFavorite ? cs.error : null,
              ),
              onPressed: () => _db.setMediaFavorite(s.uri, !s.isFavorite),
            ),
            onTap: () {
              ref
                  .read(nexoraAudioProvider.notifier)
                  .playQueue(queue, initialIndex: idx);
              _openNowPlayingSheet();
            },
          ),
        );
      },
    );
  }

  Widget _buildGroupedAudio(
    List<MediaLibraryItem> songs, {
    required bool byAlbum,
  }) {
    final map = <String, List<MediaLibraryItem>>{};
    for (final s in songs) {
      final k = byAlbum
          ? (s.album.isEmpty ? 'Unknown Album' : s.album)
          : (s.artist.isEmpty ? 'Unknown Artist' : s.artist);
      map.putIfAbsent(k, () => []).add(s);
    }
    if (map.isEmpty) {
      return NexoraEmptyState(
        icon: byAlbum ? Icons.album_outlined : Icons.person_outline,
        title: byAlbum ? 'No Albums' : 'No Artists',
        message: 'Scan device music library to group tracks automatically.',
      );
    }
    final keys = map.keys.toList()..sort();
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: keys.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (_, idx) {
        final name = keys[idx];
        final list = map[name]!;
        return Card(
          child: ListTile(
            leading: Icon(byAlbum ? Icons.album_outlined : Icons.person_outline),
            title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${list.length} track(s)'),
            trailing: const Icon(Icons.play_arrow_rounded),
            onTap: () {
              final q = list.map(_toQueueItem).toList(growable: false);
              ref.read(nexoraAudioProvider.notifier).playQueue(q);
              _openNowPlayingSheet();
            },
          ),
        );
      },
    );
  }

  Widget _buildSavedPlaylists() {
    return StreamBuilder<List<MediaPlaylist>>(
      stream: _db.select(_db.mediaPlaylists).watch(),
      builder: (context, snap) {
        final lists = snap.data ?? const <MediaPlaylist>[];
        if (lists.isEmpty) {
          return const NexoraEmptyState(
            icon: Icons.queue_music_rounded,
            title: 'No Saved Playlists',
            message: 'Play songs and tap Save Playlist in the queue sheet.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(10),
          itemCount: lists.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (_, idx) {
            final pl = lists[idx];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: Text(pl.name),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => (_db.delete(_db.mediaPlaylists)
                        ..where((t) => t.id.equals(pl.id)))
                      .go(),
                ),
                onTap: () {
                  final raw = jsonDecode(pl.itemsJson) as List<dynamic>;
                  final items = raw
                      .whereType<Map<String, dynamic>>()
                      .map(MediaQueueItem.fromJson)
                      .where((e) => !e.isVideo)
                      .toList(growable: false);
                  if (items.isNotEmpty) {
                    ref.read(nexoraAudioProvider.notifier).playQueue(items);
                    _openNowPlayingSheet();
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}
