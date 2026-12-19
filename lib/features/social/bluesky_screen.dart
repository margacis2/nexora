import 'package:material_ui/material_ui.dart';

import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'bluesky_client.dart';

/// Native Material 3 Bluesky client powered by the open AT Protocol XRPC API.
///
/// Works immediately in read-only public mode with zero login required. Optional
/// App Password login stores session tokens strictly in Android Keystore.
class BlueskyScreen extends StatefulWidget {
  const BlueskyScreen({super.key, this.client});

  final BlueskyClient? client;

  @override
  State<BlueskyScreen> createState() => _BlueskyScreenState();
}

class _BlueskyScreenState extends State<BlueskyScreen>
    with SingleTickerProviderStateMixin {
  late final BlueskyClient _client;
  late final TabController _tabs;
  final TextEditingController _searchCtrl = TextEditingController();

  BskySession? _session;
  List<BskyPost> _feed = const [];
  List<BskyPost> _timeline = const [];
  List<BskyPost> _searchResults = const [];
  bool _loadingFeed = true;
  bool _loadingTimeline = false;
  bool _loadingSearch = false;
  String? _feedError;
  String? _timelineError;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? BlueskyClient();
    _tabs = TabController(length: 3, vsync: this);
    _init();
  }

  Future<void> _init() async {
    final session = await _client.loadSession();
    if (!mounted) return;
    setState(() => _session = session);
    await _loadPublicFeed();
    if (session != null) {
      await _loadTimeline();
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPublicFeed() async {
    setState(() {
      _loadingFeed = true;
      _feedError = null;
    });
    try {
      final page = await _client.getPublicFeed();
      if (!mounted) return;
      setState(() {
        _feed = page.posts;
        _loadingFeed = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _feedError = 'Could not load public feed. Check connection and retry.';
        _loadingFeed = false;
      });
    }
  }

  Future<void> _loadTimeline() async {
    final s = _session;
    if (s == null) return;
    setState(() {
      _loadingTimeline = true;
      _timelineError = null;
    });
    try {
      final page = await _client.getTimeline(session: s);
      if (!mounted) return;
      setState(() {
        _timeline = page.posts;
        _loadingTimeline = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _timelineError = 'Could not load Following timeline. Re-sign in if token expired.';
        _loadingTimeline = false;
      });
    }
  }

  Future<void> _runSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _loadingSearch = true;
      _searchError = null;
    });
    try {
      final page = await _client.searchPosts(query: query);
      if (!mounted) return;
      setState(() {
        _searchResults = page.posts;
        _loadingSearch = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchError = 'Search failed. Check connection and try again.';
        _loadingSearch = false;
      });
    }
  }

  Future<void> _showSignInDialog() async {
    final handleCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final pdsCtrl = TextEditingController(text: BlueskyClient.defaultPdsBase);
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Sign in to Bluesky'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Use an App Password (Settings > App Passwords in Bluesky). Stored only in Android Keystore.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: handleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Handle or email',
                    hintText: 'you.bsky.social',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'App Password',
                    hintText: 'xxxx-xxxx-xxxx-xxxx',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pdsCtrl,
                  decoration: const InputDecoration(labelText: 'PDS URL (HTTPS)'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final s = await _client.createSession(
                    identifier: handleCtrl.text,
                    appPassword: passCtrl.text,
                    pdsUrl: pdsCtrl.text,
                  );
                  if (!mounted || !ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  setState(() => _session = s);
                  await _loadTimeline();
                  _tabs.animateTo(1);
                } catch (e) {
                  setDlgState(() => error = 'Sign-in failed. Verify handle and App Password.');
                }
              },
              child: const Text('Sign In'),
            ),
          ],
        ),
      ),
    );

    handleCtrl.dispose();
    passCtrl.dispose();
    pdsCtrl.dispose();
  }

  Future<void> _showComposeSheet() async {
    final s = _session;
    if (s == null) return _showSignInDialog();
    final ctrl = TextEditingController();
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 8,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New Post as @${s.handle}',
                style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 4,
              maxLength: 300,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Share something with AT Protocol...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              icon: const Icon(Icons.send_rounded),
              label: const Text('Post'),
              onPressed: () async {
                final text = ctrl.text.trim();
                if (text.isEmpty) return;
                await _client.createPost(session: s, text: text);
                if (!mounted || !ctx.mounted) return;
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Posted to Bluesky')),
                );
                await _loadTimeline();
              },
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _openThreadSheet(BskyPost post) async {
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.72,
        child: FutureBuilder<List<BskyPost>>(
          future: _client.getPostThread(post.uri),
          builder: (ctx, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return const Center(child: Text('Could not load thread.'));
            }
            final items = snap.data ?? [post];
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _BskyPostCard(
                post: items[i],
                canInteract: _session != null,
                onTap: () {},
                onAuthorTap: () => _openProfileSheet(items[i].authorDid),
                onLike: () => _like(items[i]),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openProfileSheet(String actor) async {
    await showNexoraSheet<void>(
      context: context,
      builder: (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * 0.72,
        child: FutureBuilder<(BskyProfile, BskyFeedPage)>(
          future: () async {
            final profile = await _client.getProfile(actor);
            final feed = await _client.getAuthorFeed(actor: actor);
            return (profile, feed);
          }(),
          builder: (ctx, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError || snap.data == null) {
              return const Center(child: Text('Could not load profile.'));
            }
            final (profile, feed) = snap.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(profile.displayName,
                    style: Theme.of(ctx).textTheme.headlineSmall),
                Text('@${profile.handle}',
                    style: Theme.of(ctx).textTheme.bodySmall),
                if (profile.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(profile.description),
                ],
                const SizedBox(height: 10),
                Text(
                  '${profile.followersCount} followers · ${profile.followsCount} following · ${profile.postsCount} posts',
                  style: Theme.of(ctx).textTheme.labelMedium,
                ),
                const Divider(height: 24),
                for (final p in feed.posts) ...[
                  _BskyPostCard(
                    post: p,
                    canInteract: _session != null,
                    onTap: () => _openThreadSheet(p),
                    onAuthorTap: () {},
                    onLike: () => _like(p),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _like(BskyPost post) async {
    final s = _session;
    if (s == null) return _showSignInDialog();
    try {
      await _client.likePost(session: s, post: post);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Liked post')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not like post.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bluesky'),
        actions: [
          if (_session == null)
            TextButton.icon(
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Sign In'),
              onPressed: _showSignInDialog,
            )
          else
            IconButton(
              tooltip: 'Sign out (@${_session!.handle})',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                await _client.clearSession();
                if (!mounted) return;
                setState(() {
                  _session = null;
                  _timeline = const [];
                });
              },
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: "What's Hot"),
            Tab(text: 'Following'),
            Tab(text: 'Search'),
          ],
        ),
      ),
      floatingActionButton: _session != null
          ? FloatingActionButton(
              onPressed: _showComposeSheet,
              child: const Icon(Icons.edit_rounded),
            )
          : null,
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildFeedList(
            loading: _loadingFeed,
            error: _feedError,
            posts: _feed,
            onRefresh: _loadPublicFeed,
          ),
          _session == null
              ? NexoraEmptyState(
                  icon: Icons.person_outline_rounded,
                  title: 'Sign in for Following',
                  message:
                      'Public feeds work without an account. Sign in with a Bluesky App Password to view your Following timeline and post.',
                  actionLabel: 'Sign In',
                  onAction: _showSignInDialog,
                )
              : _buildFeedList(
                  loading: _loadingTimeline,
                  error: _timelineError,
                  posts: _timeline,
                  onRefresh: _loadTimeline,
                ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(NexoraShapes.spaceMd),
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search AT Protocol posts...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward_rounded),
                      onPressed: () => _runSearch(_searchCtrl.text),
                    ),
                  ),
                  onSubmitted: _runSearch,
                ),
              ),
              Expanded(
                child: _buildFeedList(
                  loading: _loadingSearch,
                  error: _searchError,
                  posts: _searchResults,
                  onRefresh: () => _runSearch(_searchCtrl.text),
                  emptyTitle: 'Search Bluesky',
                  emptyMessage: 'Enter a topic, tag, or phrase to search public posts.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeedList({
    required bool loading,
    required String? error,
    required List<BskyPost> posts,
    required Future<void> Function() onRefresh,
    String emptyTitle = 'No posts yet',
    String emptyMessage = 'Pull down to refresh.',
  }) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(NexoraShapes.spaceMd),
        child: Column(
          children: [
            NexoraSkeletonBox(height: 112),
            SizedBox(height: 12),
            NexoraSkeletonBox(height: 112),
            SizedBox(height: 12),
            NexoraSkeletonBox(height: 112),
          ],
        ),
      );
    }
    if (error != null) {
      return NexoraEmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Offline or error',
        message: error,
        actionLabel: 'Retry',
        onAction: onRefresh,
      );
    }
    if (posts.isEmpty) {
      return NexoraEmptyState(
        icon: Icons.forum_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(NexoraShapes.spaceMd),
        itemCount: posts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _BskyPostCard(
          post: posts[i],
          canInteract: _session != null,
          onTap: () => _openThreadSheet(posts[i]),
          onAuthorTap: () => _openProfileSheet(posts[i].authorDid),
          onLike: () => _like(posts[i]),
        ),
      ),
    );
  }
}

class _BskyPostCard extends StatelessWidget {
  const _BskyPostCard({
    required this.post,
    required this.canInteract,
    required this.onTap,
    required this.onAuthorTap,
    required this.onLike,
  });

  final BskyPost post;
  final bool canInteract;
  final VoidCallback onTap;
  final VoidCallback onAuthorTap;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return NexoraCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.repostedBy != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'Reposted by ${post.repostedBy}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          InkWell(
            onTap: onAuthorTap,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundImage: post.authorAvatarUrl != null
                      ? NetworkImage(post.authorAvatarUrl!)
                      : null,
                  child: post.authorAvatarUrl == null
                      ? Text(post.authorName.characters.first.toUpperCase())
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        '@${post.authorHandle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (post.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(post.text, style: theme.textTheme.bodyMedium),
          ],
          if (post.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                post.imageUrls.first,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.chat_bubble_outline,
                  size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text('${post.replyCount}', style: theme.textTheme.labelSmall),
              const SizedBox(width: 16),
              Icon(Icons.repeat_rounded,
                  size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text('${post.repostCount}', style: theme.textTheme.labelSmall),
              const SizedBox(width: 16),
              InkWell(
                onTap: canInteract ? onLike : null,
                child: Row(
                  children: [
                    Icon(Icons.favorite_border_rounded,
                        size: 16, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text('${post.likeCount}', style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
