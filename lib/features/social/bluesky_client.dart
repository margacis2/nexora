import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Authenticated AT Protocol session stored in Android Keystore via
/// `flutter_secure_storage`. Never logged or written to plaintext SQLite.
class BskySession {
  const BskySession({
    required this.did,
    required this.handle,
    required this.accessJwt,
    required this.refreshJwt,
    this.pdsUrl = 'https://bsky.social',
  });

  final String did;
  final String handle;
  final String accessJwt;
  final String refreshJwt;
  final String pdsUrl;

  Map<String, dynamic> toJson() => {
        'did': did,
        'handle': handle,
        'accessJwt': accessJwt,
        'refreshJwt': refreshJwt,
        'pdsUrl': pdsUrl,
      };

  static BskySession? fromJson(Map<String, dynamic> json) {
    final did = (json['did'] as String?) ?? '';
    final handle = (json['handle'] as String?) ?? '';
    final access = (json['accessJwt'] as String?) ?? '';
    final refresh = (json['refreshJwt'] as String?) ?? '';
    if (did.isEmpty || access.isEmpty) return null;
    final pds = (json['pdsUrl'] as String?) ?? 'https://bsky.social';
    final safePds = pds.startsWith('https://') ? pds : 'https://bsky.social';
    return BskySession(
      did: did,
      handle: handle,
      accessJwt: access,
      refreshJwt: refresh,
      pdsUrl: safePds,
    );
  }
}

class BskyProfile {
  const BskyProfile({
    required this.did,
    required this.handle,
    required this.displayName,
    this.avatarUrl,
    this.description = '',
    this.followersCount = 0,
    this.followsCount = 0,
    this.postsCount = 0,
  });

  final String did;
  final String handle;
  final String displayName;
  final String? avatarUrl;
  final String description;
  final int followersCount;
  final int followsCount;
  final int postsCount;

  static BskyProfile fromJson(Map<String, dynamic> json) {
    final rawAvatar = json['avatar'] as String?;
    return BskyProfile(
      did: (json['did'] as String?) ?? '',
      handle: (json['handle'] as String?) ?? '',
      displayName: ((json['displayName'] as String?)?.trim().isNotEmpty == true)
          ? (json['displayName'] as String).trim()
          : (json['handle'] as String?) ?? '',
      avatarUrl: (rawAvatar != null && rawAvatar.startsWith('https://'))
          ? rawAvatar
          : null,
      description: (json['description'] as String?) ?? '',
      followersCount: (json['followersCount'] as num?)?.toInt() ?? 0,
      followsCount: (json['followsCount'] as num?)?.toInt() ?? 0,
      postsCount: (json['postsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class BskyPost {
  const BskyPost({
    required this.uri,
    required this.cid,
    required this.authorHandle,
    required this.authorName,
    required this.authorDid,
    required this.text,
    required this.createdAt,
    this.authorAvatarUrl,
    this.imageUrls = const [],
    this.likeCount = 0,
    this.repostCount = 0,
    this.replyCount = 0,
    this.repostedBy,
  });

  final String uri;
  final String cid;
  final String authorHandle;
  final String authorName;
  final String authorDid;
  final String text;
  final DateTime createdAt;
  final String? authorAvatarUrl;
  final List<String> imageUrls;
  final int likeCount;
  final int repostCount;
  final int replyCount;
  final String? repostedBy;

  static BskyPost? fromFeedViewItem(Map<String, dynamic> item) {
    final post = item['post'];
    if (post is! Map<String, dynamic>) return null;
    final reason = item['reason'];
    String? repostedBy;
    if (reason is Map<String, dynamic> &&
        reason['\$type'] == 'app.bsky.feed.defs#reasonRepost') {
      final by = reason['by'];
      if (by is Map<String, dynamic>) {
        repostedBy = (by['displayName'] as String?) ?? (by['handle'] as String?);
      }
    }
    return fromPostView(post, repostedBy: repostedBy);
  }

  static BskyPost? fromPostView(
    Map<String, dynamic> post, {
    String? repostedBy,
  }) {
    final uri = (post['uri'] as String?) ?? '';
    final cid = (post['cid'] as String?) ?? '';
    if (uri.isEmpty || cid.isEmpty) return null;

    final author = (post['author'] as Map<String, dynamic>?) ?? const {};
    final handle = (author['handle'] as String?) ?? 'unknown';
    final displayName =
        ((author['displayName'] as String?)?.trim().isNotEmpty == true)
            ? (author['displayName'] as String).trim()
            : handle;
    final rawAvatar = author['avatar'] as String?;

    final record = (post['record'] as Map<String, dynamic>?) ?? const {};
    final text = (record['text'] as String?) ?? '';
    final createdAt = DateTime.tryParse((record['createdAt'] as String?) ?? '') ??
        DateTime.now().toUtc();

    final images = <String>[];
    final embed = post['embed'];
    if (embed is Map<String, dynamic>) {
      final rawImgs = embed['images'];
      if (rawImgs is List) {
        for (final img in rawImgs.whereType<Map<String, dynamic>>()) {
          final thumb = (img['thumb'] as String?) ?? (img['fullsize'] as String?);
          if (thumb != null && thumb.startsWith('https://')) {
            images.add(thumb);
          }
        }
      }
    }

    return BskyPost(
      uri: uri,
      cid: cid,
      authorHandle: handle,
      authorName: displayName,
      authorDid: (author['did'] as String?) ?? '',
      text: text,
      createdAt: createdAt,
      authorAvatarUrl: (rawAvatar != null && rawAvatar.startsWith('https://'))
          ? rawAvatar
          : null,
      imageUrls: images,
      likeCount: (post['likeCount'] as num?)?.toInt() ?? 0,
      repostCount: (post['repostCount'] as num?)?.toInt() ?? 0,
      replyCount: (post['replyCount'] as num?)?.toInt() ?? 0,
      repostedBy: repostedBy,
    );
  }
}

class BskyFeedPage {
  const BskyFeedPage({
    required this.posts,
    this.cursor,
  });

  final List<BskyPost> posts;
  final String? cursor;
}

/// Official open AT Protocol XRPC client (`docs.bsky.app`).
///
/// Uses `https://public.api.bsky.app` for zero-login public feeds and switches
/// to the user's authenticated PDS (default `https://bsky.social`) for timeline,
/// likes, and posting when signed in with an App Password.
class BlueskyClient {
  BlueskyClient({
    Dio? dio,
    FlutterSecureStorage? storage,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent': 'NEXORA/0.2.0 (Android; ATProto)',
                },
              ),
            ),
        _storage = storage ?? const FlutterSecureStorage();

  static const String publicApiBase = 'https://public.api.bsky.app';
  static const String defaultPdsBase = 'https://bsky.social';
  static const String whatsHotFeedUri =
      'at://did:plc:z72i7hdynmk6r22z27h6tvur/app.bsky.feed.generator/whats-hot';
  static const String _sessionKey = 'nexora_bsky_session_v1';

  final Dio _dio;
  final FlutterSecureStorage _storage;

  Future<BskySession?> loadSession() async {
    final raw = await _storage.read(key: _sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return BskySession.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _sessionKey);
  }

  Future<BskySession> createSession({
    required String identifier,
    required String appPassword,
    String pdsUrl = defaultPdsBase,
  }) async {
    final cleanBase = pdsUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (!cleanBase.startsWith('https://')) {
      throw const FormatException('PDS URL must use HTTPS.');
    }
    final res = await _dio.post<Map<String, dynamic>>(
      '$cleanBase/xrpc/com.atproto.server.createSession',
      data: {
        'identifier': identifier.trim(),
        'password': appPassword.trim(),
      },
    );
    final data = res.data ?? const {};
    final session = BskySession.fromJson({
      ...data,
      'pdsUrl': cleanBase,
    });
    if (session == null) {
      throw const FormatException('Invalid session response from Bluesky.');
    }
    await _storage.write(key: _sessionKey, value: jsonEncode(session.toJson()));
    return session;
  }

  Future<BskyFeedPage> getPublicFeed({
    String feedUri = whatsHotFeedUri,
    int limit = 25,
    String? cursor,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '$publicApiBase/xrpc/app.bsky.feed.getFeed',
      queryParameters: {
        'feed': feedUri,
        'limit': limit.clamp(1, 50),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return _parseFeedPage(res.data);
  }

  Future<BskyFeedPage> getTimeline({
    required BskySession session,
    int limit = 25,
    String? cursor,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '${session.pdsUrl}/xrpc/app.bsky.feed.getTimeline',
      queryParameters: {
        'limit': limit.clamp(1, 50),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
      options: Options(headers: {'Authorization': 'Bearer ${session.accessJwt}'}),
    );
    return _parseFeedPage(res.data);
  }

  Future<BskyFeedPage> searchPosts({
    required String query,
    int limit = 25,
    String? cursor,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const BskyFeedPage(posts: []);
    final res = await _dio.get<Map<String, dynamic>>(
      '$publicApiBase/xrpc/app.bsky.feed.searchPosts',
      queryParameters: {
        'q': trimmed,
        'limit': limit.clamp(1, 50),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final data = res.data ?? const {};
    final posts = <BskyPost>[];
    final rawPosts = data['posts'];
    if (rawPosts is List) {
      for (final item in rawPosts.whereType<Map<String, dynamic>>()) {
        final p = BskyPost.fromPostView(item);
        if (p != null) posts.add(p);
      }
    }
    return BskyFeedPage(posts: posts, cursor: data['cursor'] as String?);
  }

  Future<BskyProfile> getProfile(String actor) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '$publicApiBase/xrpc/app.bsky.actor.getProfile',
      queryParameters: {'actor': actor.trim()},
    );
    return BskyProfile.fromJson(res.data ?? const {});
  }

  Future<BskyFeedPage> getAuthorFeed({
    required String actor,
    int limit = 20,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '$publicApiBase/xrpc/app.bsky.feed.getAuthorFeed',
      queryParameters: {'actor': actor.trim(), 'limit': limit.clamp(1, 50)},
    );
    return _parseFeedPage(res.data);
  }

  Future<List<BskyPost>> getPostThread(String uri) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '$publicApiBase/xrpc/app.bsky.feed.getPostThread',
      queryParameters: {'uri': uri, 'depth': 2, 'parentHeight': 2},
    );
    final out = <BskyPost>[];
    final thread = res.data?['thread'];
    if (thread is Map<String, dynamic>) {
      _collectThread(thread, out);
    }
    return out;
  }

  Future<void> createPost({
    required BskySession session,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _dio.post<Map<String, dynamic>>(
      '${session.pdsUrl}/xrpc/com.atproto.repo.createRecord',
      data: {
        'repo': session.did,
        'collection': 'app.bsky.feed.post',
        'record': {
          '\$type': 'app.bsky.feed.post',
          'text': trimmed,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
      },
      options: Options(headers: {'Authorization': 'Bearer ${session.accessJwt}'}),
    );
  }

  Future<void> likePost({
    required BskySession session,
    required BskyPost post,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '${session.pdsUrl}/xrpc/com.atproto.repo.createRecord',
      data: {
        'repo': session.did,
        'collection': 'app.bsky.feed.like',
        'record': {
          '\$type': 'app.bsky.feed.like',
          'subject': {'uri': post.uri, 'cid': post.cid},
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
      },
      options: Options(headers: {'Authorization': 'Bearer ${session.accessJwt}'}),
    );
  }

  void _collectThread(Map<String, dynamic> node, List<BskyPost> out) {
    final post = node['post'];
    if (post is Map<String, dynamic>) {
      final p = BskyPost.fromPostView(post);
      if (p != null) out.add(p);
    }
    final replies = node['replies'];
    if (replies is List) {
      for (final r in replies.whereType<Map<String, dynamic>>()) {
        final rp = r['post'];
        if (rp is Map<String, dynamic>) {
          final parsed = BskyPost.fromPostView(rp);
          if (parsed != null) out.add(parsed);
        }
      }
    }
  }

  BskyFeedPage _parseFeedPage(Map<String, dynamic>? data) {
    final posts = <BskyPost>[];
    final feed = data?['feed'];
    if (feed is List) {
      for (final item in feed.whereType<Map<String, dynamic>>()) {
        final p = BskyPost.fromFeedViewItem(item);
        if (p != null) posts.add(p);
      }
    }
    return BskyFeedPage(posts: posts, cursor: data?['cursor'] as String?);
  }
}
