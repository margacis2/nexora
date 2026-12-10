import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/core_providers.dart';
import '../../core/design/design_system.dart';
import '../../shared/widgets/nexora_ui_components.dart';

/// Shared Notification Center displaying reminders, mini-app updates,
/// download alerts, and system notices across modules.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notificationsAsync = ref.watch(notificationsStreamProvider);
    final db = ref.read(appDatabaseProvider);

    return NexoraScaffold(
      title: 'Notification Center',
      subtitle: 'Local reminders & module alerts',
      showModuleIcon: false,
      actions: [
          IconButton(
            tooltip: 'Mark all read',
            onPressed: db.markAllNotificationsRead,
            icon: const Icon(Icons.done_all_rounded),
          ),
          IconButton(
            tooltip: 'Clear notifications',
            onPressed: db.clearNotifications,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      body: SafeArea(
        child: ResponsivePageContainer(
          child: notificationsAsync.when(
            data: (items) {
              if (items.isEmpty) {
                return Center(
                  child: NexoraEmptyState(
                    icon: Icons.notifications_none_rounded,
                    title: 'All caught up',
                    message:
                        'Reminders, download completions, and mini-app updates appear here.',
                    actionLabel: 'Post Local Test Alert',
                    onAction: () => ref
                        .read(notificationServiceProvider)
                        .notify(
                          moduleId: 'system',
                          title: 'NEXORA Notification Check',
                          body:
                              'Lock-screen preview protection is active by default.',
                          route: '/settings',
                        ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(
                  vertical: NexoraShapes.spaceMd,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final entry = items[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        entry.isRead
                            ? Icons.notifications_none_rounded
                            : Icons.notifications_active_outlined,
                        color: entry.isRead
                            ? theme.disabledColor
                            : theme.colorScheme.primary,
                      ),
                      title: Text(
                        entry.title,
                        style: TextStyle(
                          fontWeight:
                              entry.isRead ? FontWeight.w500 : FontWeight.w700,
                        ),
                      ),
                      subtitle: Text('${entry.moduleId} • ${entry.body}'),
                      trailing: entry.isRead
                          ? null
                          : IconButton(
                              tooltip: 'Mark read',
                              icon: const Icon(Icons.check_circle_outline),
                              onPressed: () =>
                                  db.markNotificationRead(entry.id),
                            ),
                      onTap: () async {
                        await db.markNotificationRead(entry.id);
                        if (entry.route != null && context.mounted) {
                          context.push(entry.route!);
                        }
                      },
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text(err.toString())),
          ),
        ),
      ),
    );
  }
}
