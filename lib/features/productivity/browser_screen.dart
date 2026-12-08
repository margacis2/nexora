import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../shared/widgets/nexora_ui_components.dart';

enum SearchEngineOption {
  duckduckgo('DuckDuckGo', 'https://duckduckgo.com/?q='),
  startpage('Startpage', 'https://www.startpage.com/sp/search?query='),
  brave('Brave', 'https://search.brave.com/search?q='),
  google('Google', 'https://www.google.com/search?q=');

  const SearchEngineOption(this.label, this.searchPrefix);
  final String label;
  final String searchPrefix;
}

class _BrowserTabState {
  _BrowserTabState({
    required this.id,
    required this.isPrivate,
    required this.url,
    required this.title,
  });

  final int id;
  final bool isPrivate;
  String url;
  String title;
  WebViewController? controller;
  bool loading = false;
  bool canBack = false;
  bool canForward = false;
}

/// Lightweight Android WebView browser with tabs, private sessions, search engine
/// selection, bookmarks, history, downloads, reader mode, and desktop/mobile UA.
/// External websites never receive access to NEXORA's native mini-app bridge.
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key, this.initialUrl});

  final String? initialUrl;

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  final TextEditingController _urlCtrl = TextEditingController();
  final List<_BrowserTabState> _tabs = [];
  int _activeIndex = 0;
  int _nextTabId = 1;
  SearchEngineOption _searchEngine = SearchEngineOption.duckduckgo;
  bool _desktopUa = false;
  String? _readerText;
  String? _readerTitle;

  static const _desktopUserAgent =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36';

  @override
  void initState() {
    super.initState();
    _createTab(
      url: widget.initialUrl ?? 'https://duckduckgo.com/',
      isPrivate: false,
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  _BrowserTabState get _activeTab => _tabs[_activeIndex];

  void _createTab({
    required String url,
    required bool isPrivate,
  }) {
    final tab = _BrowserTabState(
      id: _nextTabId++,
      isPrivate: isPrivate,
      url: url,
      title: isPrivate ? 'Private Tab' : 'New Tab',
    );

    if (!kIsWeb && Platform.isAndroid) {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (newUrl) {
              if (!mounted) return;
              setState(() {
                tab.url = newUrl;
                tab.loading = true;
                if (tab.id == _activeTab.id) {
                  _urlCtrl.text = newUrl;
                }
              });
            },
            onPageFinished: (finishedUrl) async {
              final title = await tab.controller?.getTitle();
              final back = await tab.controller?.canGoBack() ?? false;
              final fwd = await tab.controller?.canGoForward() ?? false;
              if (!tab.isPrivate &&
                  (finishedUrl.startsWith('https://') ||
                      finishedUrl.startsWith('http://'))) {
                await ref.read(appDatabaseProvider).into(
                      ref.read(appDatabaseProvider).browserHistory,
                    ).insert(
                      BrowserHistoryCompanion.insert(
                        title: (title == null || title.isEmpty)
                            ? finishedUrl
                            : title,
                        url: finishedUrl,
                        visitedAt: DateTime.now().toUtc(),
                      ),
                    );
              }
              if (!mounted) return;
              setState(() {
                tab.loading = false;
                tab.url = finishedUrl;
                tab.title = (title == null || title.isEmpty)
                    ? Uri.tryParse(finishedUrl)?.host ?? finishedUrl
                    : title;
                tab.canBack = back;
                tab.canForward = fwd;
              });
            },
          ),
        );

      final platformCtrl = controller.platform;
      if (platformCtrl is AndroidWebViewController) {
        platformCtrl.setAllowFileAccess(false);
        platformCtrl.setAllowContentAccess(false);
        platformCtrl.setMixedContentMode(MixedContentMode.neverAllow);
        if (_desktopUa) {
          platformCtrl.setUserAgent(_desktopUserAgent);
        }
      }
      controller.loadRequest(Uri.parse(url));
      tab.controller = controller;
    }

    setState(() {
      _tabs.add(tab);
      _activeIndex = _tabs.length - 1;
      _urlCtrl.text = tab.url;
      _readerText = null;
    });
  }

  String _resolveInputToUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return _activeTab.url;
    if (trimmed.startsWith('https://') || trimmed.startsWith('http://')) {
      return trimmed;
    }
    if (!trimmed.contains(' ') && trimmed.contains('.')) {
      return 'https://$trimmed';
    }
    return '${_searchEngine.searchPrefix}${Uri.encodeQueryComponent(trimmed)}';
  }

  void _navigateToInput(String raw) {
    final target = _resolveInputToUrl(raw);
    _activeTab.url = target;
    _urlCtrl.text = target;
    setState(() => _readerText = null);
    _activeTab.controller?.loadRequest(Uri.parse(target));
  }

  Future<void> _closeTab(int index) async {
    final removed = _tabs[index];
    if (removed.isPrivate) {
      await WebViewCookieManager().clearCookies();
      await removed.controller?.clearCache();
    }
    setState(() {
      _tabs.removeAt(index);
      if (_tabs.isEmpty) {
        _createTab(url: 'https://duckduckgo.com/', isPrivate: false);
      } else {
        _activeIndex = _activeIndex.clamp(0, _tabs.length - 1);
        _urlCtrl.text = _activeTab.url;
      }
    });
  }

  Future<void> _toggleDesktopUa() async {
    final next = !_desktopUa;
    setState(() => _desktopUa = next);
    for (final t in _tabs) {
      await t.controller?.setUserAgent(next ? _desktopUserAgent : null);
    }
    await _activeTab.controller?.reload();
  }

  Future<void> _toggleReaderMode() async {
    if (_readerText != null) {
      setState(() => _readerText = null);
      return;
    }
    final ctrl = _activeTab.controller;
    if (ctrl == null) {
      setState(() {
        _readerTitle = _activeTab.title;
        _readerText =
            'Reader mode extracts article text when a live page is loaded on Android WebView.';
      });
      return;
    }
    try {
      final raw = await ctrl.runJavaScriptReturningResult(
        '(function(){var a=document.querySelector("article")||document.body;return JSON.stringify({t:document.title,c:(a?a.innerText:"")});})()',
      );
      var str = raw.toString();
      if (str.startsWith('"') && str.endsWith('"')) {
        str = jsonDecode(str) as String;
      }
      final map = jsonDecode(str) as Map<String, dynamic>;
      setState(() {
        _readerTitle = (map['t'] as String?) ?? _activeTab.title;
        _readerText = (map['c'] as String?) ?? '';
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not extract reader text for this page.')),
        );
      }
    }
  }

  Future<void> _downloadCurrentPage() async {
    final url = _activeTab.url;
    final uri = Uri.tryParse(url);
    if (uri == null || !{'https', 'http'}.contains(uri.scheme)) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dlDir = Directory(p.join(docs.path, 'downloads'));
      await dlDir.create(recursive: true);
      final name = uri.pathSegments.isNotEmpty && uri.pathSegments.last.isNotEmpty
          ? uri.pathSegments.last
          : 'page_${DateTime.now().millisecondsSinceEpoch}.html';
      final savePath = p.join(dlDir.path, name);
      await Dio().download(url, savePath);
      await ref.read(notificationServiceProvider).notify(
            moduleId: 'downloads',
            title: 'Download complete',
            body: 'Saved $name',
            route: '/files',
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Downloaded to $savePath')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }

  Future<void> _addBookmark() async {
    final db = ref.read(appDatabaseProvider);
    await db.into(db.browserBookmarks).insert(
          BrowserBookmarksCompanion.insert(
            title: _activeTab.title,
            url: _activeTab.url,
            createdAt: DateTime.now().toUtc(),
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bookmarked ${_activeTab.title}')),
      );
    }
  }

  Future<void> _clearBrowsingData() async {
    final db = ref.read(appDatabaseProvider);
    await db.delete(db.browserHistory).go();
    await WebViewCookieManager().clearCookies();
    for (final t in _tabs) {
      await t.controller?.clearCache();
      await t.controller?.clearLocalStorage();
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cleared history, cookies, and WebView cache.')),
      );
    }
  }

  Future<void> _showLibrarySheet() async {
    final db = ref.read(appDatabaseProvider);
    final bookmarks = await db.select(db.browserBookmarks).get();
    final history = await (db.select(db.browserHistory)
          ..orderBy([
            (t) => OrderingTerm(expression: t.visitedAt, mode: OrderingMode.desc),
          ])
          ..limit(30))
        .get();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(
              tabs: [Tab(text: 'Bookmarks'), Tab(text: 'History')],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ListView.builder(
                    itemCount: bookmarks.length,
                    itemBuilder: (c, i) {
                      final b = bookmarks[i];
                      return ListTile(
                        leading: const Icon(Icons.bookmark_outline),
                        title: Text(b.title),
                        subtitle: Text(b.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await (db.delete(db.browserBookmarks)
                                  ..where((t) => t.id.equals(b.id)))
                                .go();
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _navigateToInput(b.url);
                        },
                      );
                    },
                  ),
                  ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (c, i) {
                      final h = history[i];
                      return ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(h.title),
                        subtitle: Text(h.url, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () {
                          Navigator.pop(ctx);
                          _navigateToInput(h.url);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tab = _activeTab;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 6,
        title: TextField(
          controller: _urlCtrl,
          onSubmitted: _navigateToInput,
          textInputAction: TextInputAction.go,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search (${_searchEngine.label}) or enter URL',
            prefixIcon: Icon(
              tab.isPrivate ? Icons.visibility_off_outlined : Icons.lock_outline,
              size: 18,
            ),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Browser options',
            onSelected: (value) async {
              switch (value) {
                case 'new_tab':
                  _createTab(url: 'https://duckduckgo.com/', isPrivate: false);
                case 'private_tab':
                  _createTab(url: 'https://duckduckgo.com/', isPrivate: true);
                case 'bookmark':
                  await _addBookmark();
                case 'library':
                  await _showLibrarySheet();
                case 'reader':
                  await _toggleReaderMode();
                case 'ua':
                  await _toggleDesktopUa();
                case 'download':
                  await _downloadCurrentPage();
                case 'external':
                  final uri = Uri.tryParse(tab.url);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                case 'clear':
                  await _clearBrowsingData();
                case 'engine':
                  final nextIdx =
                      (_searchEngine.index + 1) % SearchEngineOption.values.length;
                  setState(() => _searchEngine = SearchEngineOption.values[nextIdx]);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'new_tab', child: Text('New Tab')),
              const PopupMenuItem(value: 'private_tab', child: Text('New Private Tab')),
              const PopupMenuItem(value: 'bookmark', child: Text('Add Bookmark')),
              const PopupMenuItem(value: 'library', child: Text('Bookmarks & History')),
              PopupMenuItem(
                value: 'reader',
                child: Text(_readerText == null ? 'Reader Mode' : 'Exit Reader Mode'),
              ),
              PopupMenuItem(
                value: 'ua',
                child: Text(_desktopUa ? 'Use Mobile User-Agent' : 'Use Desktop User-Agent'),
              ),
              PopupMenuItem(
                value: 'engine',
                child: Text('Search Engine: ${_searchEngine.label}'),
              ),
              const PopupMenuItem(value: 'download', child: Text('Download Page / File')),
              const PopupMenuItem(value: 'external', child: Text('Open in System Browser')),
              const PopupMenuItem(value: 'clear', child: Text('Clear Browsing Data')),
            ],
          ),
        ],
        bottom: tab.loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Tab strip + nav controls
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: tab.canBack ? () => tab.controller?.goBack() : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Forward',
                    onPressed:
                        tab.canForward ? () => tab.controller?.goForward() : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Reload',
                    onPressed: () => tab.controller?.reload(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                  ),
                  const VerticalDivider(),
                  for (var i = 0; i < _tabs.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        avatar: _tabs[i].isPrivate
                            ? const Icon(Icons.visibility_off_outlined, size: 16)
                            : null,
                        label: Text(
                          _tabs[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        selected: i == _activeIndex,
                        onPressed: () {
                          setState(() {
                            _activeIndex = i;
                            _urlCtrl.text = _tabs[i].url;
                            _readerText = null;
                          });
                        },
                        onDeleted: () => _closeTab(i),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: _readerText != null
                  ? ResponsivePageContainer(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        children: [
                          Text(
                            _readerTitle ?? 'Reader Mode',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 12),
                          SelectableText(_readerText!),
                        ],
                      ),
                    )
                  : (tab.controller != null && !kIsWeb && Platform.isAndroid)
                      ? WebViewWidget(controller: tab.controller!)
                      : ResponsivePageContainer(
                          child: Center(
                            child: NexoraEmptyState(
                              icon: Icons.public_outlined,
                              title: 'NEXORA Lightweight Browser',
                              message:
                                  'Current URL: ${tab.url}\n\n'
                                  'Uses Android System WebView without exposing NEXORA native mini-app bridge APIs. '
                                  'Note: Sites with strict anti-WebView/SSO policies should be opened in your external browser.',
                              actionLabel: 'Open External Browser',
                              onAction: () => launchUrl(
                                Uri.parse(tab.url),
                                mode: LaunchMode.externalApplication,
                              ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
