import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../features/ai_center/ai_center_screen.dart' deferred as ai_mod;
import '../../features/communication/communication_screen.dart';
import '../../features/documents/documents_center_screen.dart' deferred as docs_mod;
import '../../features/documents/pdf_tools_screen.dart' deferred as pdf_mod;
import '../../features/explore/explore_screen.dart';
import '../../features/file_manager/file_manager_screen.dart' deferred as files_mod;
import '../../features/finance/expenses_screen.dart';
import '../../features/games/games_screen.dart' deferred as games_mod;
import '../../features/home/home_screen.dart';
import '../../features/maps/maps_screen.dart' deferred as maps_mod;
import '../../features/media_center/media_center_screen.dart' deferred as media_mod;
import '../../features/miniapp_runtime/declarative_miniapp_screen.dart'
    deferred as decl_mod;
import '../../features/miniapp_runtime/miniapp_recents_screen.dart';
import '../../features/miniapp_runtime/miniapp_runtime_screen.dart' deferred as runtime_mod;
import '../../features/miniapp_store/miniapp_store_screen.dart' deferred as store_mod;
import '../../features/miniapp_studio/miniapp_studio_screen.dart' deferred as studio_mod;
import '../../features/productivity/browser_screen.dart' deferred as browser_mod;
import '../../features/productivity/calculator_screen.dart';
import '../../features/productivity/calendar_screen.dart' deferred as cal_mod;
import '../../features/productivity/converter_screen.dart';
import '../../features/productivity/image_editor_screen.dart' deferred as img_mod;
import '../../features/productivity/notes_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/notifications_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/share/nexora_share_screen.dart' deferred as share_mod;
import '../../features/social/bluesky_screen.dart' deferred as bsky_mod;
import '../../shared/widgets/adaptive_shell.dart';
import '../../shared/widgets/nexora_ui_components.dart';

class _DeferredFeatureRoute extends StatefulWidget {
  const _DeferredFeatureRoute({
    required this.libraryKey,
    required this.loader,
    required this.builder,
  });

  final String libraryKey;
  final Future<void> Function() loader;
  final Widget Function() builder;

  static final Set<String> _loadedKeys = <String>{};

  @override
  State<_DeferredFeatureRoute> createState() => _DeferredFeatureRouteState();
}

class _DeferredFeatureRouteState extends State<_DeferredFeatureRoute> {
  Future<void>? _future;

  @override
  void initState() {
    super.initState();
    if (!_DeferredFeatureRoute._loadedKeys.contains(widget.libraryKey)) {
      _future = widget.loader().then((_) {
        _DeferredFeatureRoute._loadedKeys.add(widget.libraryKey);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_DeferredFeatureRoute._loadedKeys.contains(widget.libraryKey)) {
      return widget.builder();
    }
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.done) {
          return widget.builder();
        }
        return const Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  NexoraSkeletonBox(height: 64),
                  SizedBox(height: 16),
                  NexoraSkeletonBox(height: 180),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Application router with 4 primary adaptive destinations (Home, Explore,
/// Search, Settings) and deep-linkable module routes.
final appRouterProvider = Provider<GoRouter>((ref) {
  final recentsService = ref.read(appRecentsServiceProvider);
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdaptiveShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/recents',
                builder: (context, state) => const MiniAppRecentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/store',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'miniapp_store',
          child: _DeferredFeatureRoute(
            libraryKey: 'store',
            loader: store_mod.loadLibrary,
            builder: () => store_mod.MiniAppStoreScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/miniapp/:appId',
        builder: (context, state) => _DeferredFeatureRoute(
          libraryKey: 'runtime',
          loader: runtime_mod.loadLibrary,
          builder: () => runtime_mod.MiniAppRuntimeScreen(
            appId: Uri.decodeComponent(state.pathParameters['appId'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: '/tools/converter',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'converter',
          child: ConverterScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/pdf',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'pdf_tools',
          child: _DeferredFeatureRoute(
            libraryKey: 'pdf',
            loader: pdf_mod.loadLibrary,
            builder: () => pdf_mod.PdfToolsScreen(
              initialFilePath: state.uri.queryParameters['path'],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/tools/image-editor',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'image_editor',
          child: _DeferredFeatureRoute(
            libraryKey: 'image_editor',
            loader: img_mod.loadLibrary,
            builder: () => img_mod.ImageEditorScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/tools/notes',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'notes',
          child: NotesScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/calendar',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'calendar',
          child: _DeferredFeatureRoute(
            libraryKey: 'calendar',
            loader: cal_mod.loadLibrary,
            builder: () => cal_mod.CalendarScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/tools/browser',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'browser',
          child: _DeferredFeatureRoute(
            libraryKey: 'browser',
            loader: browser_mod.loadLibrary,
            builder: () => browser_mod.BrowserScreen(
              initialUrl: state.uri.queryParameters['url'],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/tools/expenses',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'expenses',
          child: ExpensesScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/calculator',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'calculator',
          child: CalculatorScreen(),
        ),
      ),
      GoRoute(
        path: '/media',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'media_center',
          child: _DeferredFeatureRoute(
            libraryKey: 'media',
            loader: media_mod.loadLibrary,
            builder: () => media_mod.MediaCenterScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'documents',
          child: _DeferredFeatureRoute(
            libraryKey: 'documents',
            loader: docs_mod.loadLibrary,
            builder: () => docs_mod.DocumentsCenterScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/files',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'file_manager',
          child: _DeferredFeatureRoute(
            libraryKey: 'files',
            loader: files_mod.loadLibrary,
            builder: () => files_mod.FileManagerScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/communication',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'communication',
          child: CommunicationScreen(),
        ),
      ),
      GoRoute(
        path: '/ai',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'ai_center',
          child: _DeferredFeatureRoute(
            libraryKey: 'ai',
            loader: ai_mod.loadLibrary,
            builder: () => ai_mod.AiCenterScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/maps',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'maps',
          child: _DeferredFeatureRoute(
            libraryKey: 'maps',
            loader: maps_mod.loadLibrary,
            builder: () => maps_mod.MapsScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/studio',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'store',
          child: _DeferredFeatureRoute(
            libraryKey: 'studio',
            loader: studio_mod.loadLibrary,
            builder: () => studio_mod.MiniAppStudioScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/games',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'media',
          child: _DeferredFeatureRoute(
            libraryKey: 'games',
            loader: games_mod.loadLibrary,
            builder: () => games_mod.GamesScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/share',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'files',
          child: _DeferredFeatureRoute(
            libraryKey: 'share',
            loader: share_mod.loadLibrary,
            builder: () => share_mod.NexoraShareScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/social/bluesky',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'communication',
          child: _DeferredFeatureRoute(
            libraryKey: 'bluesky',
            loader: bsky_mod.loadLibrary,
            builder: () => bsky_mod.BlueskyScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '/declarative-demo',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'store',
          child: _DeferredFeatureRoute(
            libraryKey: 'declarative',
            loader: decl_mod.loadLibrary,
            builder: () => decl_mod.DeclarativeMiniAppScreen(),
          ),
        ),
      ),
    ],
  );

  String? lastRecordedUri;
  void onRouteChanged() {
    final loc = router.routeInformationProvider.value.uri.toString();
    if (loc != lastRecordedUri) {
      lastRecordedUri = loc;
      recentsService.recordRouteOpened(loc);
    }
  }

  router.routerDelegate.addListener(onRouteChanged);
  ref.onDispose(() {
    router.routerDelegate.removeListener(onRouteChanged);
    router.dispose();
  });
  return router;
});
