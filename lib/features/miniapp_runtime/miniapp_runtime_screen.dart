import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../app/providers/core_providers.dart';
import '../../app/theme/nexora_theme.dart';
import '../../core/database/app_database.dart';
import '../../core/miniapp_installer/miniapp_manifest.dart';
import '../../core/miniapp_runtime/miniapp_bridge_handler.dart';
import '../../core/miniapp_runtime/miniapp_local_server.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Executes an installed mini-app inside a hardened, origin-isolated WebView
/// (Types A & B) or launches vetted external integrations (Type C).
class MiniAppRuntimeScreen extends ConsumerStatefulWidget {
  const MiniAppRuntimeScreen({super.key, required this.appId});

  final String appId;

  @override
  ConsumerState<MiniAppRuntimeScreen> createState() =>
      _MiniAppRuntimeScreenState();
}

class _MiniAppRuntimeScreenState extends ConsumerState<MiniAppRuntimeScreen> {
  InstalledMiniApp? _app;
  MiniAppLocalOriginServer? _server;
  WebViewController? _controller;
  String? _currentUrl;
  String? _errorMessage;
  bool _loading = true;
  bool _pageLoading = false;

  @override
  void initState() {
    super.initState();
    _bootMiniApp();
  }

  @override
  void dispose() {
    _server?.stop();
    super.dispose();
  }

  Future<void> _bootMiniApp() async {
    final db = ref.read(appDatabaseProvider);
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

    if (app.type == MiniAppType.external.name) {
      if (mounted) {
        setState(() {
          _app = app;
          _loading = false;
        });
      }
      return;
    }

    final rootDir = Directory(app.installPath);
    if (!rootDir.existsSync()) {
      if (mounted) {
        setState(() {
          _app = app;
          _loading = false;
          _errorMessage = 'Mini-app directory missing on disk.';
        });
      }
      return;
    }

    final declaredPerms = _parsePermissions(app.permissionsJson);
    final server = MiniAppLocalOriginServer(
      appRootDir: rootDir,
      networkAllowed: app.networkAllowed,
    );
    await server.start();

    final bridge = MiniAppBridgeHandler(
      app: app,
      declaredPermissions: declaredPerms,
      expectedOrigin: server.origin,
      sessionToken: server.sessionToken,
      database: db,
      permissionManager: ref.read(permissionManagerProvider),
      notificationService: ref.read(notificationServiceProvider),
      onRequestPermission: (perm) => _promptPermissionDialog(app, perm),
      onThemeRequest: _currentThemePayload,
      onNavigateExternal: _openExternalHttps,
      onCloseMiniApp: () {
        if (mounted) context.pop();
      },
    );

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'NexoraBridge',
        onMessageReceived: (JavaScriptMessage msg) async {
          final response = await bridge.handleMessage(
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
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                _pageLoading = true;
              });
            }
          },
          onPageFinished: (url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                _pageLoading = false;
              });
            }
          },
          onNavigationRequest: (NavigationRequest req) {
            final uri = Uri.tryParse(req.url);
            if (uri == null) return NavigationDecision.prevent;
            final reqOrigin = '${uri.scheme}://${uri.host}:${uri.port}';
            if (reqOrigin == server.origin) {
              return NavigationDecision.navigate;
            }
            if (!app.networkAllowed) {
              _showBlockedNotice(
                'Blocked external request (${uri.host}): offline-only mini-app.',
              );
              return NavigationDecision.prevent;
            }
            if (uri.scheme == 'https') {
              _openExternalHttps(req.url);
            }
            return NavigationDecision.prevent;
          },
        ),
      );

    final platformCtrl = controller.platform;
    if (platformCtrl is AndroidWebViewController) {
      await platformCtrl.setAllowFileAccess(false);
      await platformCtrl.setAllowContentAccess(false);
      await platformCtrl.setGeolocationEnabled(false);
      await platformCtrl.setMixedContentMode(MixedContentMode.neverAllow);
      await platformCtrl.setUseWideViewPort(true);
      await platformCtrl.setOnPlatformPermissionRequest((request) async {
        await request.deny();
      });
    }

    final startUri = server.entryUri(app.entry);
    _currentUrl = startUri.toString();
    await controller.loadRequest(startUri);

    await db.recordActivity(
      moduleId: app.id,
      actionTitle: 'Launched ${app.name}',
      subtitle: 'Mini-App v${app.version}',
      route: '/miniapp/${Uri.encodeComponent(app.id)}',
    );

    if (!mounted) {
      await server.stop();
      return;
    }
    setState(() {
      _app = app;
      _server = server;
      _controller = controller;
      _loading = false;
    });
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
    return result ?? false;
  }

  Future<bool> _openExternalHttps(String? target) async {
    if (target == null) return false;
    final uri = Uri.tryParse(target);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showBlockedNotice(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showPermissionsSheet() async {
    final app = _app;
    if (app == null) return;
    final declared = _parsePermissions(app.permissionsJson);
    final permMgr = ref.read(permissionManagerProvider);
    final saved = await permMgr.getPermissionsMap(app.id);

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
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
                  'Origin: ${_server?.origin ?? "External"} • '
                  'Network: ${app.networkAllowed ? "Allowed (HTTPS)" : "Blocked (Offline)"}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (declared.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('This mini-app requests no native bridge permissions.'),
                  )
                else
                  for (final perm in declared)
                    SwitchListTile(
                      title: Text(MiniAppPermissionCatalog.labelFor(perm)),
                      subtitle: Text(MiniAppPermissionCatalog.descriptionFor(perm)),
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
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;

    return Scaffold(
      appBar: AppBar(
        title: Text(app?.name ?? 'Mini-App Runtime'),
        actions: [
          if (app != null && _controller != null)
            IconButton(
              tooltip: 'Reload',
              onPressed: () => _controller?.reload(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          if (app != null)
            IconButton(
              tooltip: 'Permissions & Sandbox',
              onPressed: _showPermissionsSheet,
              icon: const Icon(Icons.shield_outlined),
            ),
        ],
        bottom: _pageLoading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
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
                : app != null && app.type == MiniAppType.external.name
                    ? _ExternalMiniAppView(app: app)
                    : (_controller != null && (!kIsWeb && Platform.isAndroid))
                        ? WebViewWidget(controller: _controller!)
                        : ResponsivePageContainer(
                            child: Center(
                              child: NexoraEmptyState(
                                icon: Icons.android_outlined,
                                title: app?.name ?? 'Mini-App',
                                message:
                                    'Sandboxed origin ready (${_server?.origin ?? ""}). WebView rendering runs on Android devices.',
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
