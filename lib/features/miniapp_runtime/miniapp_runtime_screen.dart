import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/logging/nexora_logger.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../core/miniapp_runtime/miniapp_bridge_handler.dart';
import '../../core/miniapp_runtime/miniapp_local_server.dart';
import '../../core/miniapp_runtime/miniapp_navigation_policy.dart';
import '../../core/miniapp_runtime/miniapp_session_manager.dart';
import '../../platform/android/nexora_webview_bridge.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Executes an installed mini-app inside an isolated WebView runtime (`static` /
/// `web` / `native` over localhost origin, `"webapp"` over HTTPS allowlisted hosts)
/// or external intent integration (`external`), with Recents session preservation.
class MiniAppRuntimeScreen extends ConsumerStatefulWidget {
  const MiniAppRuntimeScreen({super.key, required this.appId});

  final String appId;

  @override
  ConsumerState<MiniAppRuntimeScreen> createState() =>
      _MiniAppRuntimeScreenState();
}

class _MiniAppRuntimeScreenState extends ConsumerState<MiniAppRuntimeScreen>
    with WidgetsBindingObserver {
  InstalledMiniApp? _app;
  MiniAppManifest? _manifest;
  MiniAppLocalOriginServer? _server;
  WebViewController? _controller;
  int? _webViewId;
  String? _currentUrl;
  String? _errorMessage;
  String? _webLoadError;
  bool _loading = true;
  bool _pageLoading = false;
  int _progress = 0;
  bool _canGoBack = false;
  bool _canGoForward = false;
  bool _hasOpenDialog = false;
  bool _immersiveAppMode = false;
  Widget? _fullscreenWidget;
  void Function()? _hideCustomWidget;

  String? _injectCssText;
  String? _injectJsText;
  final List<String> _injectJsChunks = [];
  String _lastInjectStatus = 'pending';
  late final MiniAppSessionManager _sessionManager;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sessionManager = ref.read(miniAppSessionManagerProvider);
    _bootMiniApp();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      NexoraWebViewBridge.instance.flushCookies(_webViewId);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_webViewId != null) {
      NexoraWebViewBridge.instance.detachCallbacks(_webViewId!);
    }
    if (_sessionManager.activeForegroundAppId == widget.appId) {
      _sessionManager.setForegroundApp(null);
    }
    super.dispose();
  }

  Future<void> _bootMiniApp() async {
    final db = ref.read(appDatabaseProvider);
    final sessionMgr = ref.read(miniAppSessionManagerProvider);
    final app = await (db.select(db.installedMiniApps)
          ..where((t) => t.id.equals(widget.appId)))
        .getSingleOrNull();

    if (app == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = 'Mini-app "${widget.appId}" is not installed.';
        });
      }
      return;
    }

    if (!app.isEnabled) {
      if (mounted) {
        setState(() {
          _app = app;
          _loading = false;
          _errorMessage =
              'This mini-app is currently disabled. Enable it in Mini-App Store to run.';
        });
      }
      return;
    }

    final manifest = _parseManifestFromRecord(app);
    if (manifest.type == MiniAppType.external) {
      if (mounted) {
        setState(() {
          _app = app;
          _manifest = manifest;
          _loading = false;
        });
      }
      return;
    }

    // Resume live controller seamlessly from Recents without reloading DOM/scroll state.
    final liveSession = sessionMgr.getLiveSession(app.id);
    if (liveSession != null && !liveSession.isDisposed && liveSession.controller != null) {
      sessionMgr.setForegroundApp(app.id);
      _app = app;
      _manifest = manifest;
      _immersiveAppMode = manifest.isWebApp;
      _server = liveSession.server;
      _controller = liveSession.controller;
      _webViewId = liveSession.webViewIdentifier;
      _currentUrl = liveSession.currentUrl;
      _canGoBack = liveSession.canGoBack;
      _canGoForward = liveSession.canGoForward;
      await _loadInjectAssets(app, manifest);
      if (liveSession.controller != null) {
        await _applyInjections(liveSession.controller!, manifest);
      }
      _attachNativeCallbacks();
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }

    final rootDir = Directory(app.installPath);
    if (manifest.type.isStaticLocal && !rootDir.existsSync()) {
      if (mounted) {
        setState(() {
          _app = app;
          _manifest = manifest;
          _loading = false;
          _errorMessage = 'Mini-app directory missing on disk.';
        });
      }
      return;
    }

    await _loadInjectAssets(app, manifest);

    MiniAppLocalOriginServer? server;
    if (manifest.type.isStaticLocal) {
      server = MiniAppLocalOriginServer(
        appRootDir: rootDir,
        networkAllowed: app.networkAllowed,
      );
      await server.start();
    }

    final bridgeAllowed =
        !manifest.isWebApp || manifest.exposeBridge;
    MiniAppBridgeHandler? bridge;
    if (bridgeAllowed) {
      bridge = MiniAppBridgeHandler(
        app: app,
        manifest: manifest,
        declaredPermissions: manifest.permissions,
        expectedOrigin: server?.origin ?? '',
        sessionToken: server?.sessionToken ?? '',
        database: db,
        permissionManager: ref.read(permissionManagerProvider),
        notificationService: ref.read(notificationServiceProvider),
        onRequestPermission: (perm) => _promptPermissionDialog(app, perm),
        onThemeRequest: _currentThemePayload,
        onNavigateExternal: (target) => _confirmOpenInBrowser(
          Uri.tryParse(target ?? '') ?? Uri(),
          manifest,
        ),
        onCloseMiniApp: _explicitCloseMiniApp,
      );
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted);

    if (bridge != null) {
      await controller.addJavaScriptChannel(
        'NexoraBridge',
        onMessageReceived: (JavaScriptMessage msg) async {
          final response = await bridge!.handleMessage(
            rawMessage: msg.message,
            currentPageUrl: _currentUrl,
          );
          final escaped = jsonEncode(response);
          if (mounted) {
            await _controller?.runJavaScript(
              'if (window.__nexoraResolveBridgeCall) { window.__nexoraResolveBridgeCall($escaped); }',
            );
          }
        },
      );
    }

    if (manifest.isWebApp) {
      _immersiveAppMode = true;
    }

    await controller.setNavigationDelegate(
      NavigationDelegate(
        onProgress: (pVal) {
          if (mounted) {
            setState(() => _progress = pVal);
          }
        },
        onPageStarted: (url) {
          if (mounted) {
            setState(() {
              _currentUrl = url;
              _pageLoading = true;
              _webLoadError = null;
            });
          }
        },
        onUrlChange: (change) async {
          final url = change.url;
          if (url != null) {
            _currentUrl = url;
          }
          await _applyInjections(controller, manifest);
          await _refreshNavState();
        },
        onPageFinished: (url) async {
          _currentUrl = url;
          await _applyInjections(controller, manifest);
          await _refreshNavState();
          if (mounted) {
            setState(() => _pageLoading = false);
          }
        },
        onWebResourceError: (error) {
          if ((error.isForMainFrame ?? true) && mounted) {
            setState(() {
              _pageLoading = false;
              _webLoadError =
                  'Failed to load page (${error.description}). Check your connection and retry.';
            });
          }
        },
        onNavigationRequest: (NavigationRequest req) {
          final uri = Uri.tryParse(req.url);
          if (uri == null) return NavigationDecision.prevent;

          final decision = MiniAppNavigationPolicy.evaluateNavigation(
            manifest: manifest,
            uri: uri,
            localOrigin: server?.origin,
          );
          if (!req.isMainFrame) {
            // Allow HTTPS embedded iframes (e.g. Google reCAPTCHA, OAuth widgets)
            // without popping external-browser dialogs, while blocking custom
            // schemes and insecure http:// subframes.
            if (decision == MiniAppNavDecision.blockCustomScheme ||
                decision == MiniAppNavDecision.blockDisallowed) {
              NexoraLogger.info(
                'MiniAppNav',
                'Blocked subframe host: ${uri.host.isEmpty ? uri.scheme : uri.host}',
              );
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          }
          switch (decision) {
            case MiniAppNavDecision.allowInWebView:
              return NavigationDecision.navigate;
            case MiniAppNavDecision.blockCustomScheme:
              NexoraLogger.info(
                'MiniAppNav',
                'Blocked custom-scheme host: ${uri.host.isEmpty ? uri.scheme : uri.host}',
              );
              _handleBlockedCustomScheme(uri);
              return NavigationDecision.prevent;
            case MiniAppNavDecision.openInBrowserOrConfirm:
              NexoraLogger.info(
                'MiniAppNav',
                'Blocked external-host navigation: ${uri.host.isEmpty ? uri.scheme : uri.host}',
              );
              _confirmOpenInBrowser(uri, manifest);
              return NavigationDecision.prevent;
            case MiniAppNavDecision.blockDisallowed:
              NexoraLogger.info(
                'MiniAppNav',
                'Blocked disallowed host: ${uri.host.isEmpty ? uri.scheme : uri.host}',
              );
              _showNotice(
                'Blocked request to ${uri.host.isEmpty ? uri.scheme : uri.host}.',
              );
              return NavigationDecision.prevent;
          }
        },
      ),
    );

    int? webViewId;
    final platformCtrl = controller.platform;
    if (platformCtrl is AndroidWebViewController) {
      webViewId = platformCtrl.webViewIdentifier;
      await platformCtrl.setAllowFileAccess(false);
      await platformCtrl.setAllowContentAccess(false);
      await platformCtrl.setMixedContentMode(MixedContentMode.neverAllow);
      await platformCtrl.setUseWideViewPort(true);
      await platformCtrl.setGeolocationEnabled(
        manifest.permissions.contains('location'),
      );

      await platformCtrl.setOnShowFileSelector(_handleFileSelector);

      await platformCtrl.setCustomWidgetCallbacks(
        onShowCustomWidget: (widget, onCustomWidgetHidden) {
          if (mounted) {
            setState(() {
              _fullscreenWidget = widget;
              _hideCustomWidget = onCustomWidgetHidden;
            });
          } else {
            onCustomWidgetHidden();
          }
        },
        onHideCustomWidget: () {
          if (mounted) {
            setState(() {
              _fullscreenWidget = null;
              _hideCustomWidget = null;
            });
          }
        },
      );

      await platformCtrl.setGeolocationPermissionsPromptCallbacks(
        onShowPrompt: (params) async {
          final allowed = await _ensureDeclaredAndGrantPermission(
            app,
            manifest,
            'location',
            androidPermissions: const ['android.permission.ACCESS_FINE_LOCATION'],
          );
          return GeolocationPermissionsResponse(
            allow: allowed,
            retain: allowed,
          );
        },
      );

      await platformCtrl.setOnPlatformPermissionRequest((request) async {
        final neededPerms = <String>[];
        final androidPerms = <String>[];
        for (final t in request.types) {
          if (t == WebViewPermissionResourceType.camera) {
            neededPerms.add('camera');
            androidPerms.add('android.permission.CAMERA');
          } else if (t == WebViewPermissionResourceType.microphone) {
            neededPerms.add('microphone');
            androidPerms.add('android.permission.RECORD_AUDIO');
          }
        }
        if (neededPerms.isEmpty) {
          await request.deny();
          return;
        }
        var allAllowed = true;
        for (var i = 0; i < neededPerms.length; i++) {
          final ok = await _ensureDeclaredAndGrantPermission(
            app,
            manifest,
            neededPerms[i],
            androidPermissions: [androidPerms[i]],
          );
          if (!ok) {
            allAllowed = false;
            break;
          }
        }
        if (allAllowed) {
          await request.grant();
        } else {
          await request.deny();
        }
      });

      final isDark = mounted &&
          Theme.of(context).brightness == Brightness.dark;
      final safeProfile =
          'nexora_app_${app.id.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';
      await NexoraWebViewBridge.instance.configureWebView(
        webViewId: webViewId,
        profileName: safeProfile,
        acceptCookies: true,
        acceptThirdPartyCookies: manifest.isWebApp,
        darkMode: isDark,
        interceptPopups: true,
        interceptDownloads: manifest.isWebApp,
        userAgent: manifest.isWebApp &&
                manifest.userAgent == MiniAppUserAgentMode.mobile
            ? NexoraUserAgents.mobileChromeMatchedSentinel
            : null,
      );
    }

    // Resume last saved URL from Drift Recents if valid & allowed, else startUrl/entry.
    final recentRow = await db.getMiniAppRecent(app.id);
    Uri initialUri;
    final defaultStartUri = manifest.isWebApp
        ? Uri.parse(manifest.startUrl!)
        : server!.entryUri(manifest.entry);
    final savedUri = recentRow?.lastUrl != null
        ? Uri.tryParse(recentRow!.lastUrl!)
        : null;
    if (savedUri != null &&
        MiniAppNavigationPolicy.evaluateNavigation(
              manifest: manifest,
              uri: savedUri,
              localOrigin: server?.origin,
            ) ==
            MiniAppNavDecision.allowInWebView) {
      initialUri = savedUri;
    } else {
      initialUri = defaultStartUri;
    }

    _app = app;
    _manifest = manifest;
    _server = server;
    _controller = controller;
    _webViewId = webViewId;
    _currentUrl = initialUri.toString();

    _attachNativeCallbacks();

    final session = MiniAppSession(
      appId: app.id,
      appName: app.name,
      appType: manifest.type.serializedName,
      iconPath: app.iconPath,
      manifest: manifest,
      server: server,
      controller: controller,
      webViewIdentifier: webViewId,
      currentUrl: _currentUrl!,
    );
    sessionMgr.setForegroundApp(app.id);
    await sessionMgr.registerOrTouchSession(session);

    await controller.loadRequest(initialUri);

    await db.recordActivity(
      moduleId: app.id,
      actionTitle: 'Launched ${app.name}',
      subtitle: 'Mini-App v${app.version}',
      route: '/miniapp/${Uri.encodeComponent(app.id)}',
    );

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  MiniAppManifest _parseManifestFromRecord(InstalledMiniApp app) {
    final diskManifest = File(p.join(app.installPath, 'manifest.json'));
    if (diskManifest.existsSync()) {
      try {
        return MiniAppManifest.parseJson(diskManifest.readAsStringSync());
      } catch (_) {}
    }
    if (app.manifestJson.trim().isNotEmpty && app.manifestJson.trim() != '{}') {
      try {
        return MiniAppManifest.parseJson(app.manifestJson);
      } catch (_) {}
    }
    return MiniAppManifest(
      id: app.id,
      name: app.name,
      version: app.version,
      developer: app.developer,
      description: app.description,
      type: MiniAppType.parse(app.type),
      entry: app.entry,
      minimumHostVersion: app.minimumHostVersion,
      permissions: _parsePermissions(app.permissionsJson),
      network: app.networkAllowed,
      offline: app.offlineCapable,
      license: app.license,
      startUrl: app.type == MiniAppType.webapp.name ? app.entry : null,
      allowedHosts: app.type == MiniAppType.webapp.name
          ? [Uri.parse(app.entry).host]
          : const [],
    );
  }

  Future<void> _loadInjectAssets(
    InstalledMiniApp app,
    MiniAppManifest manifest,
  ) async {
    final db = ref.read(appDatabaseProvider);
    final cssBuf = StringBuffer();
    if (manifest.injectCssFiles.isNotEmpty) {
      for (final rel in manifest.injectCssFiles) {
        final f = File(p.join(app.installPath, rel));
        if (await f.exists()) {
          cssBuf.writeln(await f.readAsString());
        }
      }
    }
    final override = await db.getMiniAppCssOverride(app.id);
    if (override != null &&
        override.cssContent.isNotEmpty &&
        override.cssVersion != manifest.cssVersion) {
      // Append remote CSS tweaks after bundled controls CSS so floating panel
      // and control styles are never wiped out by a single-file cssUrl override.
      cssBuf.writeln(override.cssContent);
    }
    final combinedCss = cssBuf.toString().trim();
    if (combinedCss.isNotEmpty) _injectCssText = combinedCss;
    _injectJsChunks.clear();
    if (manifest.injectJsFiles.isNotEmpty) {
      final buf = StringBuffer();
      for (final rel in manifest.injectJsFiles) {
        final f = File(p.join(app.installPath, rel));
        if (await f.exists()) {
          final text = (await f.readAsString()).trim();
          if (text.isNotEmpty) {
            _injectJsChunks.add(text);
            buf.writeln(text);
          }
        }
      }
      final combined = buf.toString().trim();
      if (combined.isNotEmpty) _injectJsText = combined;
    }
    // Check background CSS registry update without blocking launch.
    ref
        .read(miniAppRegistryProvider)
        .syncCssOverrideIfNeeded(
          appId: app.id,
          currentCssVersion: manifest.cssVersion,
        )
        .then((updatedCss) {
      if (updatedCss != null && updatedCss.isNotEmpty && mounted) {
        _injectCssText = updatedCss;
        if (_controller != null && _manifest != null) {
          _applyInjections(_controller!, _manifest!);
        }
      }
    });
  }

  Future<void> _applyInjections(
    WebViewController controller,
    MiniAppManifest manifest,
  ) async {
    if (!manifest.isWebApp &&
        _injectCssText == null &&
        _injectJsText == null) {
      return;
    }
    final css = _injectCssText;
    if (css != null && css.isNotEmpty) {
      final isDark =
          mounted && Theme.of(context).brightness == Brightness.dark;
      final js = '''
(function() {
  try {
    document.documentElement.style.colorScheme = ${jsonEncode(isDark ? 'dark' : 'light')};
    var existing = document.getElementById('nexora-injected-css');
    if (!existing) {
      existing = document.createElement('style');
      existing.id = 'nexora-injected-css';
      (document.head || document.documentElement).appendChild(existing);
    }
    existing.textContent = ${jsonEncode(css)};
  } catch (_) {}
})();
''';
      try {
        await controller.runJavaScript(js);
      } catch (e) {
        NexoraLogger.warn('MiniAppInject', 'CSS injection failed', e);
      }
    }
    String? err;
    final chunks = _injectJsChunks.isNotEmpty
        ? _injectJsChunks
        : (_injectJsText != null && _injectJsText!.isNotEmpty
            ? [_injectJsText!]
            : const <String>[]);
    for (var i = 0; i < chunks.length; i++) {
      try {
        await controller.runJavaScript(chunks[i]);
      } catch (e) {
        err = 'chunk[$i]: $e';
        NexoraLogger.warn('MiniAppInject', 'JS chunk[$i] failed', e);
      }
    }
    try {
      final probe = await controller.runJavaScriptReturningResult(
        "Boolean(document.getElementById('nx-ig-fab'))",
      );
      _lastInjectStatus =
          'css=${css?.length ?? 0}B, jsChunks=${chunks.length}, fab=$probe${err != null ? ", err=$err" : ""}';
    } catch (e) {
      _lastInjectStatus =
          'css=${css?.length ?? 0}B, jsChunks=${chunks.length}, probeErr=$e${err != null ? ", err=$err" : ""}';
    }
  }

  void _attachNativeCallbacks() {
    final id = _webViewId;
    if (id == null) return;
    NexoraWebViewBridge.instance.attachCallbacks(
      webViewId: id,
      onWindowOpen: (url) {
        final manifest = _manifest;
        final controller = _controller;
        if (manifest == null || controller == null) return;
        final uri = Uri.tryParse(url);
        if (uri == null) return;
        final decision = MiniAppNavigationPolicy.evaluateNavigation(
          manifest: manifest,
          uri: uri,
          localOrigin: _server?.origin,
        );
        if (decision == MiniAppNavDecision.allowInWebView) {
          controller.loadRequest(uri);
        } else if (decision == MiniAppNavDecision.blockCustomScheme) {
          _handleBlockedCustomScheme(uri);
        } else if (decision == MiniAppNavDecision.openInBrowserOrConfirm) {
          _confirmOpenInBrowser(uri, manifest);
        }
      },
      onDownloadStart: (url, contentDisposition, mimetype, contentLength) {
        _handleWebDownload(url, contentDisposition);
      },
    );
  }

  Future<List<String>> _handleFileSelector(FileSelectorParams params) async {
    final allowMultiple = params.mode == FileSelectorMode.openMultiple;
    final acceptsImagesOrVideo = params.acceptTypes.any(
      (t) =>
          t.contains('image') ||
          t.contains('video') ||
          t.endsWith('.jpg') ||
          t.endsWith('.png') ||
          t.endsWith('.mp4'),
    );
    final fileType = acceptsImagesOrVideo ? FileType.media : FileType.any;
    if (allowMultiple) {
      final picked = await FilePicker.pickFiles(type: fileType);
      return picked
          .where((f) => f.path != null && f.path!.isNotEmpty)
          .map((f) => Uri.file(f.path!).toString())
          .toList(growable: false);
    }
    final single = await FilePicker.pickFile(type: fileType);
    if (single == null || single.path == null || single.path!.isEmpty) {
      return const [];
    }
    return [Uri.file(single.path!).toString()];
  }

  Future<void> _handleWebDownload(
    String url,
    String? contentDisposition,
  ) async {
    final app = _app;
    final manifest = _manifest;
    if (app == null || manifest == null) return;
    final ok = await _ensureDeclaredAndGrantPermission(app, manifest, 'downloads');
    if (!ok) {
      _showNotice('Download blocked: permission not granted.');
      return;
    }
    try {
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme.toLowerCase() != 'https') return;
      final dir = await getApplicationDocumentsDirectory();
      final dlDir = Directory(p.join(dir.path, 'Downloads', 'MiniApps'));
      await dlDir.create(recursive: true);
      final rawName = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : 'download_${DateTime.now().millisecondsSinceEpoch}';
      final safeName = rawName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final savePath = p.join(dlDir.path, safeName);
      await Dio().download(url, savePath);
      await ref.read(notificationServiceProvider).notify(
            moduleId: app.id,
            title: 'Download Complete',
            body: '$safeName saved inside NEXORA Downloads.',
            route: '/files',
          );
      _showNotice('Saved $safeName');
    } catch (e) {
      _showNotice('Download failed: $e');
    }
  }

  Future<bool> _ensureDeclaredAndGrantPermission(
    InstalledMiniApp app,
    MiniAppManifest manifest,
    String permission, {
    List<String> androidPermissions = const [],
  }) async {
    if (!manifest.permissions.contains(permission)) return false;
    final mgr = ref.read(permissionManagerProvider);
    final saved = await mgr.getSavedDecision(app.id, permission);
    var granted = saved ?? await _promptPermissionDialog(app, permission);
    if (saved == null) {
      await mgr.setPermission(
        appId: app.id,
        permission: permission,
        granted: granted,
      );
    }
    if (granted && androidPermissions.isNotEmpty) {
      final osResult = await ref
          .read(androidPlatformBridgeProvider)
          .requestPermissions(androidPermissions);
      granted = osResult.values.every((v) => v);
    }
    return granted;
  }

  void _handleBlockedCustomScheme(Uri uri) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Blocked redirect to external app (${uri.scheme}:)'),
        action: SnackBarAction(
          label: 'Open anyway?',
          onPressed: () async {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          },
        ),
      ),
    );
  }

  Future<bool> _confirmOpenInBrowser(
    Uri uri,
    MiniAppManifest manifest,
  ) async {
    if (!mounted || uri.scheme.toLowerCase() != 'https') return false;
    setState(() => _hasOpenDialog = true);
    final openBrowser = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('External Link'),
        content: Text(
          '"${uri.host}" is outside ${manifest.name}\'s allowed hosts. Open in NEXORA Browser?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay Here'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Open in Browser'),
          ),
        ],
      ),
    );
    if (mounted) setState(() => _hasOpenDialog = false);
    if (openBrowser == true && mounted) {
      context.push('/tools/browser?url=${Uri.encodeComponent(uri.toString())}');
      return true;
    }
    return false;
  }

  Future<void> _refreshNavState() async {
    final c = _controller;
    if (c == null) return;
    final canBack = await c.canGoBack();
    final canFwd = await c.canGoForward();
    if (_app != null) {
      await ref.read(miniAppSessionManagerProvider).updateSessionNavigation(
            _app!.id,
            url: _currentUrl ?? '',
            canGoBack: canBack,
            canGoForward: canFwd,
          );
    }
    if (mounted) {
      setState(() {
        _canGoBack = canBack;
        _canGoForward = canFwd;
      });
    }
  }

  Future<void> _handleBackNavigation() async {
    final c = _controller;
    final canBack = c != null ? await c.canGoBack() : _canGoBack;
    final step = MiniAppNavigationPolicy.resolveBackAction(
      hasOpenOverlay: _fullscreenWidget != null || _hasOpenDialog,
      canGoBack: canBack,
    );

    switch (step) {
      case MiniAppBackAction.dismissOverlay:
        if (_fullscreenWidget != null) {
          _hideCustomWidget?.call();
          if (mounted) {
            setState(() {
              _fullscreenWidget = null;
              _hideCustomWidget = null;
            });
          }
        }
        return;
      case MiniAppBackAction.webViewGoBack:
        await c?.goBack();
        await _refreshNavState();
        return;
      case MiniAppBackAction.minimizeToRecents:
        await _minimizeToRecents();
        return;
    }
  }

  Future<void> _minimizeToRecents() async {
    await NexoraWebViewBridge.instance.flushCookies(_webViewId);
    Uint8List? snap;
    if (_webViewId != null) {
      snap = await NexoraWebViewBridge.instance.captureSnapshot(_webViewId!);
    }
    if (_app != null) {
      await ref.read(miniAppSessionManagerProvider).minimizeSession(
            _app!.id,
            currentUrl: _currentUrl,
            snapshotBytes: snap,
          );
    }
    if (mounted && context.canPop()) {
      context.pop();
    } else if (mounted) {
      context.go('/home');
    }
  }

  Future<void> _explicitCloseMiniApp() async {
    if (_app != null) {
      await ref.read(miniAppSessionManagerProvider).closeSession(_app!.id);
    }
    if (mounted && context.canPop()) {
      context.pop();
    } else if (mounted) {
      context.go('/home');
    }
  }

  Future<void> _goHome() async {
    final manifest = _manifest;
    final c = _controller;
    if (manifest == null || c == null) return;
    final homeUri = manifest.isWebApp
        ? Uri.parse(manifest.startUrl!)
        : _server?.entryUri(manifest.entry);
    if (homeUri != null) {
      await c.loadRequest(homeUri);
    }
  }

  List<String> _parsePermissions(String raw) {
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<String>().toList();
    } catch (_) {
      return const [];
    }
  }

  Map<String, String> _currentThemePayload() {
    if (!mounted) {
      return const {'brightness': 'dark'};
    }
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return {
      'brightness': isDark ? 'dark' : 'light',
      'primaryColor': _hexColor(theme.colorScheme.primary),
      'surfaceColor': _hexColor(theme.colorScheme.surface),
      'backgroundColor': _hexColor(theme.scaffoldBackgroundColor),
      'onSurfaceColor': _hexColor(theme.colorScheme.onSurface),
    };
  }

  String _hexColor(Color c) {
    final argb = c.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  }

  Future<bool> _promptPermissionDialog(
    InstalledMiniApp app,
    String permission,
  ) async {
    if (!mounted) return false;
    setState(() => _hasOpenDialog = true);
    final label = MiniAppPermissionCatalog.labelFor(permission);
    final desc = MiniAppPermissionCatalog.descriptionFor(permission);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Allow ${app.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(desc),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Deny'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    if (mounted) setState(() => _hasOpenDialog = false);
    return result ?? false;
  }

  void _showNotice(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showImmersiveMenuSheet() async {
    final app = _app;
    if (app == null || !mounted) return;
    setState(() => _hasOpenDialog = true);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      app.name,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _handleBackNavigation();
                    },
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  IconButton(
                    tooltip: 'Forward',
                    onPressed: _canGoForward
                        ? () async {
                            Navigator.pop(ctx);
                            if (await _controller?.canGoForward() == true) {
                              await _controller?.goForward();
                              await _refreshNavState();
                            }
                          }
                        : null,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                  IconButton(
                    tooltip: 'Reload',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _controller?.reload();
                    },
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton(
                    tooltip: 'Home',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _goHome();
                    },
                    icon: const Icon(Icons.home_outlined),
                  ),
                ],
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: const Text('Minimize to Recents'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _minimizeToRecents();
                },
              ),
              ListTile(
                leading: Icon(
                  _immersiveAppMode
                      ? Icons.web_asset_rounded
                      : Icons.fullscreen_rounded,
                ),
                title: Text(
                  _immersiveAppMode
                      ? 'Show Browser Toolbar'
                      : 'Switch to Fullscreen App Mode',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _immersiveAppMode = !_immersiveAppMode);
                },
              ),
              ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Permissions & Sandbox'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showPermissionsSheet();
                },
              ),
              if (_webViewId != null)
                ListTile(
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text('WebView Debug Info'),
                  onTap: () {
                    final id = _webViewId!;
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => MiniAppWebViewDebugScreen(
                          webViewId: id,
                          appName: app.name,
                          injectStatus: _lastInjectStatus,
                        ),
                      ),
                    );
                  },
                ),
              if (_currentUrl != null && _currentUrl!.startsWith('https://'))
                ListTile(
                  leading: const Icon(Icons.open_in_browser_rounded),
                  title: const Text('Open Current Page in Browser'),
                  onTap: () async {
                    final uri = Uri.tryParse(_currentUrl!);
                    Navigator.pop(ctx);
                    if (uri != null) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                ),
              ListTile(
                leading: Icon(
                  Icons.close_rounded,
                  color: Theme.of(ctx).colorScheme.error,
                ),
                title: Text(
                  'Close ${app.name}',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _explicitCloseMiniApp();
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) setState(() => _hasOpenDialog = false);
  }

  Future<void> _showPermissionsSheet() async {
    final app = _app;
    final manifest = _manifest;
    if (app == null || manifest == null) return;
    final declared = manifest.permissions;
    final permMgr = ref.read(permissionManagerProvider);
    final saved = await permMgr.getPermissionsMap(app.id);

    if (!mounted) return;
    setState(() => _hasOpenDialog = true);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(NexoraTokens.spaceMd),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${app.name} Sandbox & Permissions',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  manifest.isWebApp
                      ? 'Type: WebApp • Hosts: ${manifest.allowedHosts.join(", ")} • '
                          'Bridge: ${manifest.exposeBridge ? "Opt-in" : "Disabled"}'
                      : 'Origin: ${_server?.origin ?? "External"} • '
                          'Network: ${app.networkAllowed ? "Allowed (HTTPS)" : "Blocked (Offline)"}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (declared.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child:
                        Text('This mini-app requests no native permissions.'),
                  )
                else
                  for (final perm in declared)
                    SwitchListTile(
                      title: Text(MiniAppPermissionCatalog.labelFor(perm)),
                      subtitle: Text(
                        MiniAppPermissionCatalog.descriptionFor(perm),
                      ),
                      value: saved[perm] ?? false,
                      onChanged: (val) async {
                        await permMgr.setPermission(
                          appId: app.id,
                          permission: perm,
                          granted: val,
                        );
                        setModalState(() => saved[perm] = val);
                      },
                    ),
                const SizedBox(height: 8),
                if (_webViewId != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.bug_report_outlined, size: 18),
                      label: const Text('WebView Debug Info'),
                      onPressed: () {
                        final id = _webViewId!;
                        Navigator.pop(ctx);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MiniAppWebViewDebugScreen(
                              webViewId: id,
                              appName: app.name,
                              injectStatus: _lastInjectStatus,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted) setState(() => _hasOpenDialog = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    final manifest = _manifest;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: _fullscreenWidget != null
          ? Scaffold(
              backgroundColor: Colors.black,
              body: SafeArea(
                child: Stack(
                  children: [
                    Positioned.fill(child: _fullscreenWidget!),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.fullscreen_exit_rounded),
                        label: const Text('Exit'),
                        onPressed: () {
                          _hideCustomWidget?.call();
                          setState(() {
                            _fullscreenWidget = null;
                            _hideCustomWidget = null;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Scaffold(
              appBar: (manifest?.isWebApp == true &&
                      _immersiveAppMode &&
                      !_loading &&
                      _errorMessage == null &&
                      _webLoadError == null)
                  ? null
                  : AppBar(
                leading: IconButton(
                  tooltip: 'Switch to NEXORA',
                  onPressed: _minimizeToRecents,
                  icon: const Icon(Icons.apps_rounded),
                ),
                title: Text(
                  app?.name ?? 'Mini-App Runtime',
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  if (manifest?.isWebApp == true && app != null)
                    IconButton(
                      tooltip: 'Fullscreen App Mode',
                      onPressed: () =>
                          setState(() => _immersiveAppMode = true),
                      icon: const Icon(Icons.fullscreen_rounded),
                    ),
                  if (app != null)
                    IconButton(
                      tooltip: 'Recents',
                      onPressed: () async {
                        final router = GoRouter.of(context);
                        await _minimizeToRecents();
                        router.go('/recents');
                      },
                      icon: const Icon(Icons.layers_outlined),
                    ),
                  if (app != null)
                    IconButton(
                      tooltip: 'Permissions & Sandbox',
                      onPressed: _showPermissionsSheet,
                      icon: const Icon(Icons.shield_outlined),
                    ),
                  if (app != null)
                    IconButton(
                      tooltip: 'Close Mini-App',
                      onPressed: _explicitCloseMiniApp,
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
                bottom: _pageLoading
                    ? PreferredSize(
                        preferredSize: const Size.fromHeight(3),
                        child: LinearProgressIndicator(
                          value: _progress > 0 && _progress < 100
                              ? _progress / 100.0
                              : null,
                          minHeight: 3,
                        ),
                      )
                    : null,
              ),
              body: SafeArea(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                        ? ResponsivePageContainer(
                            child: Center(
                              child: NexoraEmptyState(
                                icon: Icons.gpp_maybe_outlined,
                                title: 'Cannot launch mini-app',
                                message: _errorMessage!,
                                actionLabel: 'Back to Store',
                                onAction: () => context.push('/store'),
                              ),
                            ),
                          )
                        : app != null && manifest?.type == MiniAppType.external
                            ? _ExternalMiniAppView(app: app)
                            : _webLoadError != null
                                ? ResponsivePageContainer(
                                    child: Center(
                                      child: NexoraEmptyState(
                                        icon: Icons.wifi_off_rounded,
                                        title: 'Offline or Unavailable',
                                        message: _webLoadError!,
                                        actionLabel: 'Retry',
                                        onAction: () {
                                          setState(() => _webLoadError = null);
                                          _controller?.reload();
                                        },
                                      ),
                                    ),
                                  )
                                : (_controller != null &&
                                        (!kIsWeb && Platform.isAndroid))
                                    ? (manifest?.isWebApp == true &&
                                            _immersiveAppMode)
                                        ? Stack(
                                            children: [
                                              Positioned.fill(
                                                child: WebViewWidget(
                                                  controller: _controller!,
                                                ),
                                              ),
                                              if (_pageLoading)
                                                Positioned(
                                                  top: 0,
                                                  left: 0,
                                                  right: 0,
                                                  child: LinearProgressIndicator(
                                                    value: _progress > 0 &&
                                                            _progress < 100
                                                        ? _progress / 100.0
                                                        : null,
                                                    minHeight: 2.5,
                                                  ),
                                                ),
                                              Positioned(
                                                top: 6,
                                                left: 0,
                                                right: 0,
                                                child: Center(
                                                  child: Material(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.65),
                                                    shape:
                                                        const StadiumBorder(),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                    children: [
                                                      InkWell(
                                                        customBorder:
                                                            const StadiumBorder(),
                                                        onTap:
                                                            _minimizeToRecents,
                                                        child: const Padding(
                                                          padding: EdgeInsets
                                                              .fromLTRB(
                                                            10,
                                                            6,
                                                            8,
                                                            6,
                                                          ),
                                                          child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Icon(
                                                                Icons
                                                                    .apps_rounded,
                                                                size: 16,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                              SizedBox(
                                                                  width: 4),
                                                              Text(
                                                                'NEXORA',
                                                                style:
                                                                    TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      Container(
                                                        width: 1,
                                                        height: 16,
                                                        color: Colors.white24,
                                                      ),
                                                      InkWell(
                                                        customBorder:
                                                            const StadiumBorder(),
                                                        onTap:
                                                            _showImmersiveMenuSheet,
                                                        child: const Padding(
                                                          padding: EdgeInsets
                                                              .fromLTRB(
                                                            8,
                                                            6,
                                                            10,
                                                            6,
                                                          ),
                                                          child: Icon(
                                                            Icons
                                                                .more_horiz_rounded,
                                                            size: 18,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Column(
                                            children: [
                                              Expanded(
                                                child: WebViewWidget(
                                                  controller: _controller!,
                                                ),
                                              ),
                                              _MiniAppNavToolbar(
                                                canGoBack: _canGoBack,
                                                canGoForward: _canGoForward,
                                                onBack: _handleBackNavigation,
                                                onForward: () async {
                                                  if (await _controller!
                                                      .canGoForward()) {
                                                    await _controller!
                                                        .goForward();
                                                    await _refreshNavState();
                                                  }
                                                },
                                                onReload: () =>
                                                    _controller!.reload(),
                                                onHome: _goHome,
                                                onMinimize: _minimizeToRecents,
                                              ),
                                            ],
                                          )
                                    : ResponsivePageContainer(
                                        child: Center(
                                          child: NexoraEmptyState(
                                            icon: Icons.android_outlined,
                                            title: app?.name ?? 'Mini-App',
                                            message: manifest?.isWebApp == true
                                                ? 'WebApp ready (${manifest!.startUrl}). Full WebView rendering runs on Android devices.'
                                                : 'Sandboxed origin ready (${_server?.origin ?? ""}). WebView rendering runs on Android devices.',
                                          ),
                                        ),
                                      ),
              ),
            ),
    );
  }
}

class _MiniAppNavToolbar extends StatelessWidget {
  const _MiniAppNavToolbar({
    required this.canGoBack,
    required this.canGoForward,
    required this.onBack,
    required this.onForward,
    required this.onReload,
    required this.onHome,
    required this.onMinimize,
  });

  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onBack;
  final VoidCallback onForward;
  final VoidCallback onReload;
  final VoidCallback onHome;
  final VoidCallback onMinimize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: MediaQuery.sizeOf(context).width,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: onBack,
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: canGoBack
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  tooltip: 'Forward',
                  onPressed: canGoForward ? onForward : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
                IconButton(
                  tooltip: 'Reload',
                  onPressed: onReload,
                  icon: const Icon(Icons.refresh_rounded),
                ),
                IconButton(
                  tooltip: 'Home',
                  onPressed: onHome,
                  icon: const Icon(Icons.home_outlined),
                ),
                IconButton(
                  tooltip: 'Minimize to Recents',
                  onPressed: onMinimize,
                  icon: const Icon(Icons.picture_in_picture_alt_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExternalMiniAppView extends ConsumerWidget {
  const _ExternalMiniAppView({required this.app});

  final InstalledMiniApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bridge = ref.read(androidPlatformBridgeProvider);
    return ResponsivePageContainer(
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(NexoraTokens.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.open_in_new_rounded, size: 42),
                const SizedBox(height: 12),
                Text(
                  app.name,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  app.description,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Type C External Integration: Opens safely in the official app or external browser without inheriting privileged NEXORA bridge APIs.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.launch_rounded),
                  label: const Text('Open External App / Browser'),
                  onPressed: () async {
                    final uri = Uri.tryParse(app.entry);
                    if (uri != null) {
                      final ok = await bridge.launchExternalIntent(app.entry);
                      if (!ok) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Diagnostic screen showing live cookie count for `instagram.com`,
/// third-party cookie state, active User-Agent, and storage flags.
class MiniAppWebViewDebugScreen extends StatefulWidget {
  const MiniAppWebViewDebugScreen({
    super.key,
    required this.webViewId,
    required this.appName,
    this.domain = 'https://www.instagram.com',
    this.injectStatus,
    this.initialInfoOverride,
  });

  final int webViewId;
  final String appName;
  final String domain;
  final String? injectStatus;
  final WebViewDebugInfo? initialInfoOverride;

  @override
  State<MiniAppWebViewDebugScreen> createState() =>
      _MiniAppWebViewDebugScreenState();
}

class _MiniAppWebViewDebugScreenState extends State<MiniAppWebViewDebugScreen> {
  WebViewDebugInfo? _info;
  bool _loading = true;
  bool _flushing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialInfoOverride != null) {
      _info = widget.initialInfoOverride;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final info = await NexoraWebViewBridge.instance.getWebViewDebugInfo(
      widget.webViewId,
      domain: widget.domain,
    );
    if (mounted) {
      setState(() {
        _info = info;
        _loading = false;
      });
    }
  }

  Future<void> _flushNow() async {
    setState(() => _flushing = true);
    await NexoraWebViewBridge.instance.flushCookies(widget.webViewId);
    if (mounted) {
      setState(() => _flushing = false);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.appName} Debug'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(NexoraTokens.spaceMd),
              children: [
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text('Cookies for instagram.com'),
                        subtitle: Text(widget.domain),
                        trailing: Text(
                          '${info?.cookieCount ?? 0}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Third-Party Cookies'),
                        trailing: Text(
                          (info?.acceptThirdPartyCookies ?? false)
                              ? 'Enabled'
                              : 'Disabled',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: (info?.acceptThirdPartyCookies ?? false)
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('First-Party Cookies'),
                        trailing: Text(
                          (info?.acceptCookies ?? false)
                              ? 'Enabled'
                              : 'Disabled',
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Profile Jar'),
                        subtitle: Text(info?.profileName ?? 'unavailable'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Active User-Agent'),
                        subtitle: SelectableText(
                          info?.userAgent.isNotEmpty == true
                              ? info!.userAgent
                              : 'Not attached',
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Storage & Mixed Content'),
                        subtitle: Text(
                          'DOM/IndexedDB: ${info?.domStorageEnabled ?? false} • '
                          'DB: ${info?.databaseEnabled ?? false} • '
                          'MixedContentMode: ${info?.mixedContentMode ?? -1}',
                        ),
                      ),
                      if (widget.injectStatus != null) ...[
                        const Divider(height: 1),
                        ListTile(
                          title: const Text('Injection Probe'),
                          subtitle: SelectableText(widget.injectStatus!),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _flushing ? null : _flushNow,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    _flushing ? 'Flushing...' : 'Flush Cookies Now',
                  ),
                ),
              ],
            ),
    );
  }
}
