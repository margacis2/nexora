import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/documents/pdf_tools_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/file_manager/file_manager_screen.dart';
import '../../features/finance/expenses_screen.dart';
import '../../features/home/home_screen.dart';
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
/// Search, Settings) and deep-linkable feature routes.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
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
        builder: (context, state) => const MiniAppStoreScreen(),
      ),
      GoRoute(
        path: '/miniapp/:appId',
        builder: (context, state) => MiniAppRuntimeScreen(
          appId: Uri.decodeComponent(state.pathParameters['appId'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/tools/converter',
        builder: (context, state) => const ConverterScreen(),
      ),
      GoRoute(
        path: '/tools/pdf',
        builder: (context, state) => PdfToolsScreen(
          initialFilePath: state.uri.queryParameters['path'],
        ),
      ),
      GoRoute(
        path: '/tools/image-editor',
        builder: (context, state) => const ImageEditorScreen(),
      ),
      GoRoute(
        path: '/tools/notes',
        builder: (context, state) => const NotesScreen(),
      ),
      GoRoute(
        path: '/tools/calendar',
        builder: (context, state) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/tools/browser',
        builder: (context, state) => BrowserScreen(
          initialUrl: state.uri.queryParameters['url'],
        ),
      ),
      GoRoute(
        path: '/tools/expenses',
        builder: (context, state) => const ExpensesScreen(),
      ),
      GoRoute(
        path: '/tools/calculator',
        builder: (context, state) => const CalculatorScreen(),
      ),
      GoRoute(
        path: '/media',
        builder: (context, state) => const _PendingMilestoneScreen(
          title: 'Media Center',
          milestone: 'Milestone 5',
        ),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => const _PendingMilestoneScreen(
          title: 'Documents Center',
          milestone: 'Milestone 5',
        ),
      ),
      GoRoute(
        path: '/files',
        builder: (context, state) => const FileManagerScreen(),
      ),
      GoRoute(
        path: '/communication',
        builder: (context, state) => const _PendingMilestoneScreen(
          title: 'Communication Center',
          milestone: 'Milestone 6',
        ),
      ),
      GoRoute(
        path: '/ai',
        builder: (context, state) => const _PendingMilestoneScreen(
          title: 'AI Center',
          milestone: 'Milestone 6',
        ),
      ),
      GoRoute(
        path: '/maps',
        builder: (context, state) => const _PendingMilestoneScreen(
          title: 'Maps & Explore',
          milestone: 'Milestone 6',
        ),
      ),
    ],
  );
});

class _PendingMilestoneScreen extends StatelessWidget {
  const _PendingMilestoneScreen({
    required this.title,
    required this.milestone,
  });

  final String title;
  final String milestone;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ResponsivePageContainer(
          child: Center(
            child: NexoraEmptyState(
              icon: Icons.construction_outlined,
              title: '$title scheduled for $milestone',
              message:
                  'Core Milestone 1 foundation is active. This module will be wired in $milestone.',
            ),
          ),
        ),
      ),
    );
  }
}
