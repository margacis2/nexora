import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../app/providers/core_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/recents/app_recents_service.dart';
import '../../platform/android/nexora_webview_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';
import 'browser_adblock_service.dart';
import 'browser_services.dart';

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
    this.groupId,
  });

  final int id;
  final bool isPrivate;
  String url;
  String title;
  String? groupId;
  int? nativeWebViewId;
  int blockedCount = 0;
  WebViewController? controller;
  bool loading = false;
  bool canBack = false;
  bool canForward = false;
}

/// Privacy-first WebView browser with local DoH ProxyController switcher,
/// filter-list AdBlocker + cosmetic CSS hiding, tab groups, incognito isolation,
/// and long-press Link / Image bottom sheets + visual search.
///
/// External websites never receive `NexoraBridge` native mini-app APIs.
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key, this.initialUrl});

  final String? initialUrl;

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  static const _dohSettingKey = 'browser_doh_settings';
  static const _visualOrderKey = 'browser_visual_search_order';
  static const _searchEngineKey = 'browser_search_engine';

  static const _desktopUserAgent =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

  static const _groupColors = <int>[
    0xFF0A84FF,
    0xFF34C759,
    0xFFFF9500,
    0xFFAF52DE,
    0xFFFF3B30,
  ];

  late final AppDatabase _db;
  late final BrowserAdBlockService _adBlock;

  final TextEditingController _urlCtrl = TextEditingController();
  final List<_BrowserTabState> _tabs = [];
  final List<BrowserTabGroup> _groups = [];
  int _activeIndex = 0;
  int _nextTabId = 1;
  int _nextGroupId = 1;

  SearchEngineOption _searchEngine = SearchEngineOption.duckduckgo;
  bool _desktopUa = false;
  String? _readerText;
  String? _readerTitle;

  // DoH & AdBlock & Visual Search state
  DohSettings _dohSettings = const DohSettings();
  bool _dohActive = false;
  int _dohPort = -1;
  String? _dohError;
  int _totalBlockedSession = 0;
  List<VisualSearchEngine> _visualOrder = const [
    VisualSearchEngine.googleLens,
    VisualSearchEngine.bingVisual,
    VisualSearchEngine.yandexImages,
  ];

  @override
  void initState() {
    super.initState();
    _db = ref.read(appDatabaseProvider);
    _adBlock = BrowserAdBlockService(database: _db);
    final initialTab = _BrowserTabState(
      id: _nextTabId++,
      isPrivate: false,
      url: widget.initialUrl ?? 'https://duckduckgo.com/',
      title: 'New Tab',
    );
    _tabs.add(initialTab);
    _activeIndex = 0;
    _urlCtrl.text = initialTab.url;
    scheduleMicrotask(() => _bootBrowser(initialTab));
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    for (final t in _tabs) {
      if (t.nativeWebViewId != null) {
        NexoraWebViewBridge.instance.detachCallbacks(t.nativeWebViewId!);
      }
    }
    super.dispose();
  }

  _BrowserTabState get _activeTab =>
      _tabs[_activeIndex.clamp(0, _tabs.length - 1)];

  Future<void> _bootBrowser(_BrowserTabState initialTab) async {
    await _loadBrowserPreferences();
    if (!mounted) return;
    if (widget.initialUrl == null) {
      final saved =
          AppRecentsService.maybeOf(context)?.getSavedState('browser');
      final lastUrl = saved?['lastUrl'] as String?;
      if (lastUrl != null &&
          (lastUrl.startsWith('https://') || lastUrl.startsWith('http://'))) {
        setState(() {
          initialTab.url = lastUrl;
          _urlCtrl.text = lastUrl;
        });
      }
    }
    await _attachAndLoadTabController(initialTab);
  }

  void _syncBrowserRecents() {
    if (!mounted || _tabs.isEmpty) return;
    final tab = _activeTab;
    AppRecentsService.maybeOf(context)?.updateTaskContext(
      'browser',
      subtitle: tab.title.isNotEmpty && tab.title != 'New Tab'
          ? '${tab.title} • ${tab.url}'
          : tab.url,
      extraState: {
        'lastUrl': tab.url,
        'title': tab.title,
        'tabsCount': _tabs.length,
      },
    );
  }

  Future<void> _handleBackNavigation() async {
    if (_readerText != null) {
      setState(() => _readerText = null);
      return;
    }
    final tab = _activeTab;
    if (tab.controller != null) {
      try {
        if (await tab.controller!.canGoBack()) {
          await tab.controller!.goBack();
          return;
        }
      } catch (_) {}
    }
    if (_tabs.length > 1) {
      await _closeTab(_activeIndex);
      return;
    }
    _syncBrowserRecents();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _loadBrowserPreferences() async {
    try {
      await _adBlock.initialize(syncNative: !kIsWeb && Platform.isAndroid);
      final engineRaw = await _db.getSetting(_searchEngineKey);
      if (engineRaw != null) {
        _searchEngine = SearchEngineOption.values.firstWhere(
          (e) => e.name == engineRaw,
          orElse: () => _searchEngine,
        );
      }

      final orderRaw = await _db.getSetting(_visualOrderKey);
      if (orderRaw != null && orderRaw.isNotEmpty) {
        final decoded = (jsonDecode(orderRaw) as List<dynamic>)
            .map(
              (n) => VisualSearchEngine.values.where((v) => v.name == n),
            )
            .expand((e) => e)
            .toList();
        for (final v in VisualSearchEngine.values) {
          if (!decoded.contains(v)) decoded.add(v);
        }
        _visualOrder = decoded;
      }

      final dohRaw = await _db.getSetting(_dohSettingKey);
      if (dohRaw != null && dohRaw.isNotEmpty) {
        _dohSettings = DohSettings.fromJson(
          jsonDecode(dohRaw) as Map<String, dynamic>,
        );
      }
      if (mounted) setState(() {});
      await _applyDohConfiguration(_dohSettings, persist: false);
    } catch (_) {}
  }

  Future<void> _applyDohConfiguration(
    DohSettings next, {
    bool persist = true,
  }) async {
    if (persist) {
      await _db.setSetting(_dohSettingKey, jsonEncode(next.toJson()));
    }
    if (!mounted) return;
    setState(() {
      _dohSettings = next;
      _dohError = null;
    });

    final url = next.resolvedDohUrl;
    if (url == null) {
      if (_dohActive) {
        await NexoraWebViewBridge.instance.stopDohProxy();
      }
      if (mounted) {
        setState(() {
          _dohActive = false;
          _dohPort = -1;
        });
      }
      return;
    }

    final res = await NexoraWebViewBridge.instance.startDohProxy(
      dohUrl: url,
      fallbackSystem: next.fallbackToSystem,
    );
    if (!mounted) return;
    setState(() {
      _dohActive = res.success;
      _dohPort = res.port;
      _dohError = res.success ? null : (res.error ?? 'DoH proxy start failed');
    });
  }

  void _createTab({
    required String url,
    required bool isPrivate,
    String? groupId,
  }) {
    final tab = _BrowserTabState(
      id: _nextTabId++,
      isPrivate: isPrivate,
      url: url,
      title: isPrivate ? 'Private Tab' : 'New Tab',
      groupId: groupId,
    );
    setState(() {
      _tabs.add(tab);
      _activeIndex = _tabs.length - 1;
      _urlCtrl.text = tab.url;
      _readerText = null;
    });
    if (!kIsWeb && Platform.isAndroid) {
      unawaited(_attachAndLoadTabController(tab));
    }
  }

  Future<void> _attachAndLoadTabController(_BrowserTabState tab) async {
    if (kIsWeb || !Platform.isAndroid || !mounted) return;
    try {
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            if (uri == null) return NavigationDecision.prevent;
            final scheme = uri.scheme.toLowerCase();
            if (scheme == 'http' ||
                scheme == 'https' ||
                scheme == 'about' ||
                scheme == 'blob' ||
                scheme == 'data') {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (newUrl) {
            if (!mounted) return;
            setState(() {
              tab.url = newUrl;
              tab.loading = true;
              if (_tabs.isNotEmpty && tab.id == _activeTab.id) {
                _urlCtrl.text = newUrl;
              }
            });
          },
          onPageFinished: (finishedUrl) async {
            final title = await tab.controller?.getTitle();
            final back = await tab.controller?.canGoBack() ?? false;
            final fwd = await tab.controller?.canGoForward() ?? false;

            final finishedHost =
                Uri.tryParse(finishedUrl)?.host.toLowerCase() ?? '';
            if (_adBlock.enabled && !_adBlock.isHostAllowlisted(finishedHost)) {
              final js = BrowserAdBlockService.buildCosmeticCssJs(
                _adBlock.activeRules.cosmeticSelectors,
              );
              if (js.isNotEmpty) {
                unawaited(tab.controller?.runJavaScript(js));
              }
            }

            if (!tab.isPrivate &&
                (finishedUrl.startsWith('https://') ||
                    finishedUrl.startsWith('http://'))) {
              await _db.into(_db.browserHistory).insert(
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
                  ? (finishedHost.isEmpty ? finishedUrl : finishedHost)
                  : title;
              tab.canBack = back;
              tab.canForward = fwd;
            });
            _syncBrowserRecents();
          },
          onWebResourceError: (err) {
            if ((err.isForMainFrame ?? true) && mounted) {
              setState(() => tab.loading = false);
            }
          },
        ),
      );

      final platformCtrl = controller.platform;
      if (platformCtrl is AndroidWebViewController) {
        await platformCtrl.setAllowFileAccess(false);
        await platformCtrl.setAllowContentAccess(false);
        await platformCtrl.setMixedContentMode(MixedContentMode.neverAllow);
        if (_desktopUa) {
          await platformCtrl.setUserAgent(_desktopUserAgent);
        }
        final webId = platformCtrl.webViewIdentifier;
        tab.nativeWebViewId = webId;
        final isDark =
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark;
        NexoraWebViewBridge.instance.attachCallbacks(
          webViewId: webId,
          onWindowOpen: (targetUrl) {
            if (mounted &&
                (targetUrl.startsWith('https://') ||
                    targetUrl.startsWith('http://'))) {
              _createTab(
                url: targetUrl,
                isPrivate: tab.isPrivate,
                groupId: tab.groupId,
              );
            }
          },
          onDownloadStart: (dlUrl, _, mime, _) {
            if (mounted) _downloadUrlToNexora(dlUrl, mimeType: mime);
          },
          onLongPress: (payload) {
            if (mounted) _showLongPressSheet(tab, payload);
          },
          onAdBlocked: (tabBlocked, totalBlocked) {
            if (!mounted) return;
            setState(() {
              tab.blockedCount = tabBlocked;
              _totalBlockedSession = totalBlocked;
            });
          },
        );
        await NexoraWebViewBridge.instance.configureWebView(
          webViewId: webId,
          profileName: tab.isPrivate ? 'nexora_incognito_${tab.id}' : null,
          acceptCookies: true,
          acceptThirdPartyCookies: !tab.isPrivate,
          darkMode: isDark,
          interceptPopups: true,
          interceptDownloads: true,
          adBlockEnabled: _adBlock.enabled,
          enableLongPress: true,
        );
      }

      if (!mounted || !_tabs.contains(tab)) return;
      setState(() => tab.controller = controller);
      await controller.loadRequest(Uri.parse(tab.url));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Browser tab fallback active: $e')),
        );
      }
    }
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
    if (removed.nativeWebViewId != null) {
      NexoraWebViewBridge.instance.detachCallbacks(removed.nativeWebViewId!);
    }
    if (removed.isPrivate) {
      await NexoraWebViewBridge.instance
          .clearProfile('nexora_incognito_${removed.id}');
      await removed.controller?.clearCache();
    }
    if (!mounted) return;
    _tabs.removeAt(index);
    if (_tabs.isEmpty) {
      _createTab(url: 'https://duckduckgo.com/', isPrivate: false);
      return;
    }
    setState(() {
      _activeIndex = _activeIndex.clamp(0, _tabs.length - 1);
      _urlCtrl.text = _activeTab.url;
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
      if (!mounted) return;
      setState(() {
        _readerTitle = (map['t'] as String?) ?? _activeTab.title;
        _readerText = (map['c'] as String?) ?? '';
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not extract reader text for this page.'),
          ),
        );
      }
    }
  }

  Future<Uint8List?> _fetchImageOrResourceBytes(
    _BrowserTabState tab,
    String sourceUrl,
  ) async {
    if (sourceUrl.startsWith('data:')) {
      return VisualSearchHelper.decodeDataUri(sourceUrl)?.bytes;
    }
    if (sourceUrl.startsWith('blob:') && tab.controller != null) {
      try {
        final raw = await tab.controller!.runJavaScriptReturningResult('''
          (async function(){
            const r = await fetch(${jsonEncode(sourceUrl)});
            const b = await r.blob();
            return await new Promise((res) => {
              const fr = new FileReader();
              fr.onloadend = () => res(fr.result || '');
              fr.readAsDataURL(b);
            });
          })();
        ''');
        final dataStr = raw.toString().replaceAll('"', '');
        return VisualSearchHelper.decodeDataUri(dataStr)?.bytes;
      } catch (_) {
        return null;
      }
    }
    if (sourceUrl.startsWith('https://') || sourceUrl.startsWith('http://')) {
      final resp = await Dio().get<List<int>>(
        sourceUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = resp.data;
      if (data != null && data.isNotEmpty) {
        return Uint8List.fromList(data);
      }
    }
    return null;
  }

  Future<void> _downloadUrlToNexora(
    String url, {
    String? mimeType,
    _BrowserTabState? sourceTab,
  }) async {
    final uri = Uri.tryParse(url);
    final rawName = (uri != null &&
            uri.pathSegments.isNotEmpty &&
            uri.pathSegments.last.isNotEmpty)
        ? uri.pathSegments.last
        : 'nexora_${DateTime.now().millisecondsSinceEpoch}.bin';
    try {
      Uint8List? bytes;
      if (url.startsWith('data:') || url.startsWith('blob:')) {
        if (sourceTab != null) {
          bytes = await _fetchImageOrResourceBytes(sourceTab, url);
        }
      } else if (uri != null && {'https', 'http'}.contains(uri.scheme)) {
        final resp = await Dio().get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
        );
        if (resp.data != null) bytes = Uint8List.fromList(resp.data!);
      }
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download failed: empty resource.')),
          );
        }
        return;
      }

      String? savedLoc;
      if (!kIsWeb && Platform.isAndroid) {
        savedLoc = await NexoraWebViewBridge.instance.saveBytesToDownloadsNexora(
          bytes: bytes,
          fileName: rawName,
          mimeType: mimeType ?? _inferMime(rawName),
        );
      }
      if (savedLoc == null) {
        final docs = await getApplicationDocumentsDirectory();
        final dlDir = Directory(p.join(docs.path, 'downloads'));
        await dlDir.create(recursive: true);
        final outFile = File(p.join(dlDir.path, rawName));
        await outFile.writeAsBytes(bytes, flush: true);
        savedLoc = outFile.path;
      }

      await ref.read(notificationServiceProvider).notify(
            moduleId: 'downloads',
            title: 'Download complete',
            body: 'Saved $rawName to Downloads/Nexora',
            route: '/files',
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved to Downloads/Nexora ($rawName)')),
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

  String _inferMime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.html')) return 'text/html';
    return 'application/octet-stream';
  }

  Future<String?> _pickOrCreateTabGroup() async {
    final nameCtrl = TextEditingController();
    var colorIdx = _groups.length % _groupColors.length;
    final chosenId = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Open in Tab Group'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_groups.isNotEmpty) ...[
                  const Text('Existing Groups'),
                  const SizedBox(height: 6),
                  for (final g in _groups)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 8,
                        backgroundColor: Color(g.colorArgb),
                      ),
                      title: Text(g.name),
                      onTap: () => Navigator.pop(ctx, g.id),
                    ),
                  const Divider(),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'New group name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < _groupColors.length; i++)
                      ChoiceChip(
                        label: CircleAvatar(
                          radius: 7,
                          backgroundColor: Color(_groupColors[i]),
                        ),
                        selected: colorIdx == i,
                        onSelected: (_) => setDlg(() => colorIdx = i),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final label = nameCtrl.text.trim().isEmpty
                    ? 'Group $_nextGroupId'
                    : nameCtrl.text.trim();
                final group = BrowserTabGroup(
                  id: 'grp_${_nextGroupId++}',
                  name: label,
                  colorArgb: _groupColors[colorIdx],
                );
                setState(() => _groups.add(group));
                Navigator.pop(ctx, group.id);
              },
              child: const Text('Create & Open'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    return chosenId;
  }

  Future<void> _showPeekPreviewDialog(String previewUrl) async {
    WebViewController? peekCtrl;
    if (!kIsWeb && Platform.isAndroid) {
      peekCtrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(Uri.parse(previewUrl));
      final pCtrl = peekCtrl.platform;
      if (pCtrl is AndroidWebViewController) {
        pCtrl.setAllowFileAccess(false);
        pCtrl.setAllowContentAccess(false);
      }
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 460,
          child: Column(
            children: [
              ListTile(
                dense: true,
                leading: const Icon(Icons.visibility_outlined),
                title: Text(
                  Uri.tryParse(previewUrl)?.host ?? previewUrl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _createTab(url: previewUrl, isPrivate: false);
                      },
                      child: const Text('Open Tab'),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: peekCtrl != null
                    ? WebViewWidget(controller: peekCtrl)
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('Preview: $previewUrl'),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runVisualImageSearch(
    _BrowserTabState tab,
    String imageUrl,
    VisualSearchEngine engine,
  ) async {
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      final target = engine.buildUrlForImageUrl(imageUrl);
      if (target != null) {
        _createTab(url: target, isPrivate: tab.isPrivate, groupId: tab.groupId);
      }
      return;
    }

    // data: or blob: URI -> fetch bytes cleanly and POST multipart to Google Lens
    if (engine == VisualSearchEngine.googleLens) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uploading image to Google Lens…')),
      );
      final bytes = await _fetchImageOrResourceBytes(tab, imageUrl);
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not read inline image bytes.')),
          );
        }
        return;
      }
      final res = await VisualSearchHelper.uploadBytesToGoogleLens(bytes);
      if (!mounted) return;
      if (res.resultUrl != null) {
        _createTab(
          url: res.resultUrl!,
          isPrivate: tab.isPrivate,
          groupId: tab.groupId,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.error ?? 'Visual search failed.')),
        );
      }
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${engine.label} only supports public http/https URLs; use Google Lens for embedded images.',
        ),
      ),
    );
  }

  Future<void> _showLongPressSheet(
    _BrowserTabState tab,
    WebViewLongPressPayload payload,
  ) async {
    final hasLink = payload.linkUrl.isNotEmpty;
    final hasImage = payload.imageUrl.isNotEmpty;
    if (!hasLink && !hasImage) return;
    final primaryVisual = _visualOrder.first;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasLink) ...[
                Text(
                  payload.linkUrl,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Open in new tab'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _createTab(url: payload.linkUrl, isPrivate: tab.isPrivate);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.workspaces_outlined),
                  title: const Text('Open in tab group'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final gid = await _pickOrCreateTabGroup();
                    if (gid != null && mounted) {
                      _createTab(
                        url: payload.linkUrl,
                        isPrivate: false,
                        groupId: gid,
                      );
                    }
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.visibility_off_outlined),
                  title: const Text('Open in incognito tab'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _createTab(url: payload.linkUrl, isPrivate: true);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.preview_outlined),
                  title: const Text('Preview page'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showPeekPreviewDialog(payload.linkUrl);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('Copy link address'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await Clipboard.setData(
                      ClipboardData(text: payload.linkUrl),
                    );
                  },
                ),
                if (payload.linkText.isNotEmpty)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.text_fields_rounded),
                    title: const Text('Copy link text'),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await Clipboard.setData(
                        ClipboardData(text: payload.linkText),
                      );
                    },
                  ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.share_rounded),
                  title: const Text('Share link'),
                  onTap: () {
                    Navigator.pop(ctx);
                    SharePlus.instance
                        .share(ShareParams(text: payload.linkUrl));
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('Download link'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _downloadUrlToNexora(payload.linkUrl, sourceTab: tab);
                  },
                ),
              ],
              if (hasLink && hasImage) const Divider(),
              if (hasImage) ...[
                Text(
                  payload.imageAlt.isNotEmpty
                      ? 'Image: ${payload.imageAlt}'
                      : 'Image options',
                  style: Theme.of(ctx).textTheme.labelLarge,
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.image_outlined),
                  title: const Text('Open image in new tab'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _createTab(url: payload.imageUrl, isPrivate: tab.isPrivate);
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.content_copy_rounded),
                  title: const Text('Copy image'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final bytes =
                        await _fetchImageOrResourceBytes(tab, payload.imageUrl);
                    if (bytes != null) {
                      final ok = await NexoraWebViewBridge.instance
                          .copyImageBytesToClipboard(bytes);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Copied image to clipboard.'
                                  : 'Image clipboard unavailable on this device.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.link_rounded),
                  title: const Text('Copy image address'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await Clipboard.setData(
                      ClipboardData(text: payload.imageUrl),
                    );
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.download_for_offline_outlined),
                  title: const Text('Download image (Downloads/Nexora)'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _downloadUrlToNexora(
                      payload.imageUrl,
                      mimeType: 'image/png',
                      sourceTab: tab,
                    );
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.ios_share_rounded),
                  title: const Text('Share image'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final bytes =
                        await _fetchImageOrResourceBytes(tab, payload.imageUrl);
                    if (bytes != null) {
                      final dir = await getTemporaryDirectory();
                      final f = File(
                        p.join(
                          dir.path,
                          'share_${DateTime.now().millisecondsSinceEpoch}.png',
                        ),
                      );
                      await f.writeAsBytes(bytes, flush: true);
                      await SharePlus.instance.share(
                        ShareParams(files: [XFile(f.path)]),
                      );
                    }
                  },
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.image_search_rounded),
                  title: Text('Search image with ${primaryVisual.label}'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _runVisualImageSearch(tab, payload.imageUrl, primaryVisual);
                  },
                ),
                if (_visualOrder.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final eng in _visualOrder.skip(1))
                          ActionChip(
                            label: Text(eng.label),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _runVisualImageSearch(tab, payload.imageUrl, eng);
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showBrowserSettingsSheet() async {
    final nextDnsCtrl = TextEditingController(text: _dohSettings.nextDnsId);
    final customDohCtrl = TextEditingController(text: _dohSettings.customUrl);
    DohTestResult? testRes;
    bool testingDns = false;
    bool updatingRules = false;

    final currentHost = Uri.tryParse(_activeTab.url)?.host.toLowerCase() ?? '';

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Text(
                'Browser Privacy, DNS & Filters',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),

              // 1. Ad Blocker Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Ad & Tracker Blocker'),
                        subtitle: Text(
                          '${_adBlock.activeRules.totalRules} active rules • $_totalBlockedSession blocked this session',
                        ),
                        value: _adBlock.enabled,
                        onChanged: (v) async {
                          await _adBlock.setEnabled(v);
                          for (final t in _tabs) {
                            if (t.nativeWebViewId != null) {
                              await NexoraWebViewBridge.instance
                                  .setWebViewAdBlock(t.nativeWebViewId!, v);
                            }
                          }
                          setModal(() {});
                          if (mounted) setState(() {});
                        },
                      ),
                      if (currentHost.isNotEmpty)
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Allowlist $currentHost'),
                          subtitle: const Text(
                            'Disable ad-blocking on this site only',
                          ),
                          value: _adBlock.isHostAllowlisted(currentHost),
                          onChanged: (_) async {
                            await _adBlock.toggleHostAllowlist(currentHost);
                            setModal(() {});
                            unawaited(_activeTab.controller?.reload());
                          },
                        ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: updatingRules
                                ? null
                                : () async {
                                    setModal(() => updatingRules = true);
                                    final r =
                                        await _adBlock.refreshFilterList();
                                    setModal(() => updatingRules = false);
                                    if (mounted) {
                                      setState(() {});
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            r.success
                                                ? 'Filter list updated (${r.ruleCount} rules).'
                                                : 'Filter update failed: ${r.error}',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.sync_rounded, size: 18),
                            label: Text(
                              updatingRules
                                  ? 'Updating…'
                                  : 'Update Filter Lists',
                            ),
                          ),
                          if (_adBlock.lastUpdatedAt != null)
                            Text(
                              'Updated ${_adBlock.lastUpdatedAt!.toLocal().toString().split(' ').first}',
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // 2. DNS-over-HTTPS Switcher
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'DNS-over-HTTPS (DoH)',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          Chip(
                            label: Text(
                              _dohActive
                                  ? 'Active (127.0.0.1:$_dohPort)'
                                  : _dohSettings.preset == DohPreset.system
                                      ? 'System DNS'
                                      : 'Fallback',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Routes NEXORA browser WebViews through a local DoH proxy via Android ProxyController. Android system-wide DNS is unaffected.',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<DohPreset>(
                        initialValue: _dohSettings.preset,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'DNS Provider',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          for (final p in DohPreset.values)
                            DropdownMenuItem(value: p, child: Text(p.label)),
                        ],
                        onChanged: (preset) async {
                          if (preset == null) return;
                          final updated = DohSettings(
                            preset: preset,
                            nextDnsId: nextDnsCtrl.text.trim(),
                            customUrl: customDohCtrl.text.trim(),
                            fallbackToSystem: _dohSettings.fallbackToSystem,
                          );
                          await _applyDohConfiguration(updated);
                          setModal(() {});
                        },
                      ),
                      if (_dohSettings.preset == DohPreset.nextDns) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: nextDnsCtrl,
                          decoration: const InputDecoration(
                            labelText: 'NextDNS Config ID (e.g. abc123)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onSubmitted: (_) async {
                            await _applyDohConfiguration(
                              DohSettings(
                                preset: DohPreset.nextDns,
                                nextDnsId: nextDnsCtrl.text.trim(),
                                customUrl: customDohCtrl.text.trim(),
                              ),
                            );
                            setModal(() {});
                          },
                        ),
                      ],
                      if (_dohSettings.preset == DohPreset.custom) ...[
                        const SizedBox(height: 8),
                        TextField(
                          controller: customDohCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Custom https://.../dns-query URL',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onSubmitted: (_) async {
                            await _applyDohConfiguration(
                              DohSettings(
                                preset: DohPreset.custom,
                                nextDnsId: nextDnsCtrl.text.trim(),
                                customUrl: customDohCtrl.text.trim(),
                              ),
                            );
                            setModal(() {});
                          },
                        ),
                      ],
                      if (_dohError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _dohError!,
                          style: TextStyle(
                            color: Theme.of(ctx).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: testingDns
                            ? null
                            : () async {
                                final dohUrl = _dohSettings.resolvedDohUrl ??
                                    DohPreset.cloudflare.baseUrl;
                                setModal(() => testingDns = true);
                                final res = await NexoraWebViewBridge.instance
                                    .testDohResolution(
                                  dohUrl: dohUrl,
                                  domain: 'example.com',
                                );
                                setModal(() {
                                  testingDns = false;
                                  testRes = res;
                                });
                              },
                        icon: const Icon(Icons.dns_outlined, size: 18),
                        label: Text(
                          testingDns
                              ? 'Testing…'
                              : 'Resolve example.com via ${_dohSettings.preset == DohPreset.system ? "1.1.1.1" : _dohSettings.preset.label}',
                        ),
                      ),
                      if (testRes != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          testRes!.success
                              ? 'Resolved: ${testRes!.ips.join(", ")} (${testRes!.latencyMs} ms)'
                              : 'Failed: ${testRes!.error}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // 3. Visual Image Search Priority Order
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Visual Image Search Order',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Drag to reorder default image search engines. Brave Search & DuckDuckGo lack URL visual search APIs and TinEye blocks direct queries (HTTP 403).',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _visualOrder.length,
                        onReorderItem: (oldIndex, newIndex) async {
                          final list = [..._visualOrder];
                          final item = list.removeAt(oldIndex);
                          list.insert(newIndex, item);
                          setState(() => _visualOrder = list);
                          setModal(() {});
                          await _db.setSetting(
                            _visualOrderKey,
                            jsonEncode(list.map((e) => e.name).toList()),
                          );
                        },
                        itemBuilder: (_, idx) {
                          final eng = _visualOrder[idx];
                          return ListTile(
                            key: ValueKey('vis_${eng.name}'),
                            dense: true,
                            leading: ReorderableDragStartListener(
                              index: idx,
                              child: const Icon(Icons.drag_handle_rounded),
                            ),
                            title: Text(
                              idx == 0 ? '${eng.label} (Default)' : eng.label,
                            ),
                            subtitle: Text(eng.note),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    nextDnsCtrl.dispose();
    customDohCtrl.dispose();
  }

  Future<void> _addBookmark() async {
    await _db.into(_db.browserBookmarks).insert(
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
    await _db.delete(_db.browserHistory).go();
    await WebViewCookieManager().clearCookies();
    for (final t in _tabs) {
      await t.controller?.clearCache();
      await t.controller?.clearLocalStorage();
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cleared history, cookies, and WebView cache.'),
        ),
      );
    }
  }

  Future<void> _showLibrarySheet() async {
    final bookmarks = await _db.select(_db.browserBookmarks).get();
    final history = await (_db.select(_db.browserHistory)
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.visitedAt, mode: OrderingMode.desc),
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
                        subtitle: Text(
                          b.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await (_db.delete(_db.browserBookmarks)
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
                        subtitle: Text(
                          h.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        titleSpacing: 6,
        title: TextField(
          controller: _urlCtrl,
          onSubmitted: _navigateToInput,
          textInputAction: TextInputAction.go,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search (${_searchEngine.label}) or URL',
            prefixIcon: Icon(
              tab.isPrivate ? Icons.visibility_off_outlined : Icons.lock_outline,
              size: 18,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Privacy, DoH & AdBlock (${tab.blockedCount} blocked)',
            onPressed: _showBrowserSettingsSheet,
            icon: Badge(
              isLabelVisible: _adBlock.enabled && tab.blockedCount > 0,
              label: Text('${tab.blockedCount}'),
              child: Icon(
                _adBlock.enabled
                    ? Icons.shield_outlined
                    : Icons.shield_moon_outlined,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Browser options',
            onSelected: (value) async {
              switch (value) {
                case 'new_tab':
                  _createTab(url: 'https://duckduckgo.com/', isPrivate: false);
                case 'private_tab':
                  _createTab(url: 'https://duckduckgo.com/', isPrivate: true);
                case 'group_tab':
                  final gid = await _pickOrCreateTabGroup();
                  if (gid != null) {
                    _createTab(
                      url: 'https://duckduckgo.com/',
                      isPrivate: false,
                      groupId: gid,
                    );
                  }
                case 'settings':
                  await _showBrowserSettingsSheet();
                case 'bookmark':
                  await _addBookmark();
                case 'library':
                  await _showLibrarySheet();
                case 'reader':
                  await _toggleReaderMode();
                case 'ua':
                  await _toggleDesktopUa();
                case 'download':
                  await _downloadUrlToNexora(tab.url, sourceTab: tab);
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
                  final next = SearchEngineOption.values[nextIdx];
                  setState(() => _searchEngine = next);
                  await _db.setSetting(_searchEngineKey, next.name);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'new_tab', child: Text('New Tab')),
              const PopupMenuItem(
                value: 'private_tab',
                child: Text('New Private Tab'),
              ),
              const PopupMenuItem(
                value: 'group_tab',
                child: Text('New Tab in Group'),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Text('DNS, AdBlock & Search Settings'),
              ),
              const PopupMenuItem(value: 'bookmark', child: Text('Add Bookmark')),
              const PopupMenuItem(
                value: 'library',
                child: Text('Bookmarks & History'),
              ),
              PopupMenuItem(
                value: 'reader',
                child: Text(
                  _readerText == null ? 'Reader Mode' : 'Exit Reader Mode',
                ),
              ),
              PopupMenuItem(
                value: 'ua',
                child: Text(
                  _desktopUa ? 'Use Mobile User-Agent' : 'Use Desktop User-Agent',
                ),
              ),
              PopupMenuItem(
                value: 'engine',
                child: Text('Search Engine: ${_searchEngine.label}'),
              ),
              const PopupMenuItem(
                value: 'download',
                child: Text('Download Page / File'),
              ),
              const PopupMenuItem(
                value: 'external',
                child: Text('Open in System Browser'),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: Text('Clear Browsing Data'),
              ),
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
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed:
                        tab.canBack ? () => tab.controller?.goBack() : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Forward',
                    onPressed: tab.canForward
                        ? () => tab.controller?.goForward()
                        : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Reload',
                    onPressed: () => tab.controller?.reload(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                  ),
                  if (_dohActive)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ActionChip(
                        label: const Text('DoH'),
                        avatar: const Icon(Icons.dns_outlined, size: 14),
                        onPressed: _showBrowserSettingsSheet,
                      ),
                    ),
                  const VerticalDivider(),
                  for (var i = 0; i < _tabs.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        avatar: _tabs[i].isPrivate
                            ? const Icon(Icons.visibility_off_outlined, size: 16)
                            : _groupAvatar(_tabs[i].groupId),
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
            const Divider(height: 1),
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
                  : (!kIsWeb && Platform.isAndroid)
                      ? (tab.controller != null
                          ? WebViewWidget(
                              key: ValueKey('browser_wv_${tab.id}'),
                              controller: tab.controller!,
                            )
                          : const Center(child: CircularProgressIndicator()))
                      : ResponsivePageContainer(
                          child: Center(
                            child: NexoraEmptyState(
                              icon: Icons.public_outlined,
                              title: 'NEXORA Lightweight Browser',
                              message:
                                  'Current URL: ${tab.url}\n'
                                  'DNS: ${_dohSettings.preset.label} • AdBlock: ${_adBlock.enabled ? "On (${_adBlock.activeRules.totalRules} rules)" : "Off"}\n\n'
                                  'Uses Android System WebView without exposing NEXORA native mini-app bridge APIs.',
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
      ),
    );
  }

  Widget? _groupAvatar(String? groupId) {
    if (groupId == null) return null;
    for (final g in _groups) {
      if (g.id == groupId) {
        return CircleAvatar(
          radius: 6,
          backgroundColor: Color(g.colorArgb),
        );
      }
    }
    return null;
  }
}
