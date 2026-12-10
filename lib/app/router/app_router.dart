import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers/core_providers.dart';
import '../../features/ai_center/ai_center_screen.dart';
import '../../features/communication/communication_screen.dart';
import '../../features/documents/documents_center_screen.dart';
import '../../features/documents/pdf_tools_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/file_manager/file_manager_screen.dart';
import '../../features/finance/expenses_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/maps/maps_screen.dart';
import '../../features/media_center/media_center_screen.dart';
import '../../features/miniapp_runtime/miniapp_recents_screen.dart';
import '../../features/miniapp_runtime/miniapp_runtime_screen.dart';
import '../../features/miniapp_store/miniapp_store_screen.dart';
import '../../features/productivity/browser_screen.dart';
import '../../features/productivity/calculator_screen.dart';
import '../../features/productivity/calendar_screen.dart';
import '../../features/productivity/converter_screen.dart';
import '../../features/productivity/image_editor_screen.dart';
import '../../features/productivity/notes_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/notifications_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../shared/widgets/adaptive_shell.dart';
import '../../shared/widgets/nexora_ui_components.dart';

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
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'miniapp_store',
          child: MiniAppStoreScreen(),
        ),
      ),
      GoRoute(
        path: '/miniapp/:appId',
        builder: (context, state) => MiniAppRuntimeScreen(
          appId: Uri.decodeComponent(state.pathParameters['appId'] ?? ''),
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
          child: PdfToolsScreen(
            initialFilePath: state.uri.queryParameters['path'],
          ),
        ),
      ),
      GoRoute(
        path: '/tools/image-editor',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'image_editor',
          child: ImageEditorScreen(),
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
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'calendar',
          child: CalendarScreen(),
        ),
      ),
      GoRoute(
        path: '/tools/browser',
        builder: (context, state) => NexoraModuleScope(
          moduleId: 'browser',
          child: BrowserScreen(
            initialUrl: state.uri.queryParameters['url'],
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
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'media_center',
          child: MediaCenterScreen(),
        ),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'documents',
          child: DocumentsCenterScreen(),
        ),
      ),
      GoRoute(
        path: '/files',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'file_manager',
          child: FileManagerScreen(),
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
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'ai_center',
          child: AiCenterScreen(),
        ),
      ),
      GoRoute(
        path: '/maps',
        builder: (context, state) => const NexoraModuleScope(
          moduleId: 'maps',
          child: MapsScreen(),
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
