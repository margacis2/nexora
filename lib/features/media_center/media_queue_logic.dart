import 'dart:math' as math;

enum MediaRepeatMode {
  off('Off'),
  all('Repeat All'),
  one('Repeat One');

  const MediaRepeatMode(this.label);
  final String label;
}

class MediaQueueItem {
  const MediaQueueItem({
    required this.name,
    required this.path,
    required this.isVideo,
    this.uri = '',
    this.artist = '',
    this.album = '',
    this.albumId = '',
    this.folderId = '',
    this.folderName = '',
    this.durationMs = 0,
  });

  final String name;
  final String path;
  final bool isVideo;
  final String uri;
  final String artist;
  final String album;
  final String albumId;
  final String folderId;
  final String folderName;
  final int durationMs;

  String get stableId => uri.isNotEmpty ? uri : path;

  Map<String, Object> toJson() => {
        'name': name,
        'path': path,
        'isVideo': isVideo,
        'uri': uri,
        'artist': artist,
        'album': album,
        'albumId': albumId,
        'folderId': folderId,
        'folderName': folderName,
        'durationMs': durationMs,
      };

  static MediaQueueItem fromJson(Map<String, dynamic> m) => MediaQueueItem(
        name: (m['name'] as String?) ?? 'Track',
        path: (m['path'] as String?) ?? '',
        isVideo: (m['isVideo'] as bool?) ?? false,
        uri: (m['uri'] as String?) ?? '',
        artist: (m['artist'] as String?) ?? '',
        album: (m['album'] as String?) ?? '',
        albumId: (m['albumId'] as String?) ?? '',
        folderId: (m['folderId'] as String?) ?? '',
        folderName: (m['folderName'] as String?) ?? '',
        durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
      );
}

/// Pure, unit-tested queue progression & A-B repeat logic for Media Center.
class MediaQueueEngine {
  const MediaQueueEngine._();

  static int? nextIndex({
    required int currentIndex,
    required int length,
    required bool shuffle,
    required MediaRepeatMode repeat,
    math.Random? random,
  }) {
    if (length <= 0) return null;
    if (repeat == MediaRepeatMode.one) {
      return currentIndex.clamp(0, length - 1);
    }
    if (shuffle && length > 1) {
      final rng = random ?? math.Random();
      var candidate = rng.nextInt(length);
      if (candidate == currentIndex) {
        candidate = (currentIndex + 1) % length;
      }
      return candidate;
    }
    if (currentIndex + 1 < length) {
      return currentIndex + 1;
    }
    if (repeat == MediaRepeatMode.all) {
      return 0;
    }
    return null;
  }

  static int? previousIndex({
    required int currentIndex,
    required int length,
    required MediaRepeatMode repeat,
  }) {
    if (length <= 0) return null;
    if (currentIndex > 0) return currentIndex - 1;
    if (repeat == MediaRepeatMode.all) return length - 1;
    return 0;
  }

  /// Reorders [items] (using ReorderableListView / onReorderItem newIndex semantics
  /// or raw index semantics) and returns adjusted [currentIndex].
  static ({List<T> items, int currentIndex}) reorderQueue<T>(
    List<T> items,
    int currentIndex,
    int oldIndex,
    int targetIndex,
  ) {
    if (items.isEmpty ||
        oldIndex < 0 ||
        oldIndex >= items.length ||
        targetIndex < 0 ||
        targetIndex >= items.length ||
        oldIndex == targetIndex) {
      return (items: List<T>.of(items), currentIndex: currentIndex);
    }
    final next = List<T>.of(items);
    final moved = next.removeAt(oldIndex);
    next.insert(targetIndex, moved);

    var nextCur = currentIndex;
    if (currentIndex == oldIndex) {
      nextCur = targetIndex;
    } else if (oldIndex < currentIndex && targetIndex >= currentIndex) {
      nextCur = currentIndex - 1;
    } else if (oldIndex > currentIndex && targetIndex <= currentIndex) {
      nextCur = currentIndex + 1;
    }
    return (items: next, currentIndex: nextCur);
  }

  static bool shouldLoopAb({
    required Duration position,
    Duration? pointA,
    Duration? pointB,
  }) {
    if (pointA == null || pointB == null || pointB <= pointA) return false;
    return position >= pointB;
  }
}
