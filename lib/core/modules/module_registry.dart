import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart';

/// Descriptor for a built-in NEXORA module registered on the platform.
class BuiltInModuleDefinition {
  const BuiltInModuleDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.route,
    required this.iconKey,
    required this.defaultPinned,
    required this.defaultSortOrder,
    required this.offlineReady,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String route;
  final String iconKey;
  final bool defaultPinned;
  final int defaultSortOrder;
  final bool offlineReady;
}

/// Central module registry that defines built-in modules, resolves module
/// icons consistently, and seeds default entries without overwriting user order.
class ModuleRegistry {
  const ModuleRegistry._();

  static const List<BuiltInModuleDefinition> builtInModules = [
    BuiltInModuleDefinition(
      id: 'miniapp_store',
      title: 'Mini-App Store',
      subtitle: 'Discover, install, and manage .nexora packages',
      category: 'Ecosystem',
      route: '/store',
      iconKey: 'store',
      defaultPinned: true,
      defaultSortOrder: 0,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'converter',
      title: 'Converter',
      subtitle: '13 offline unit categories + optional currency',
      category: 'Utilities',
      route: '/tools/converter',
      iconKey: 'converter',
      defaultPinned: true,
      defaultSortOrder: 1,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'pdf_tools',
      title: 'PDF Tools',
      subtitle: 'View, rotate, merge, split & extract pages',
      category: 'Documents',
      route: '/tools/pdf',
      iconKey: 'pdf',
      defaultPinned: true,
      defaultSortOrder: 2,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'image_editor',
      title: 'Image Editor',
      subtitle: 'Crop, filters, resize & offline export',
      category: 'Utilities',
      route: '/tools/image-editor',
      iconKey: 'image',
      defaultPinned: true,
      defaultSortOrder: 3,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'notes',
      title: 'Notes',
      subtitle: 'Offline Markdown notes & pins',
      category: 'Productivity',
      route: '/tools/notes',
      iconKey: 'notes',
      defaultPinned: false,
      defaultSortOrder: 4,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'calendar',
      title: 'Calendar',
      subtitle: 'Month, week, day & local reminders',
      category: 'Productivity',
      route: '/tools/calendar',
      iconKey: 'calendar',
      defaultPinned: false,
      defaultSortOrder: 5,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'browser',
      title: 'Browser',
      subtitle: 'Tabbed browsing, private sessions & reader mode',
      category: 'Web',
      route: '/tools/browser',
      iconKey: 'browser',
      defaultPinned: false,
      defaultSortOrder: 6,
      offlineReady: false,
    ),
    BuiltInModuleDefinition(
      id: 'media_center',
      title: 'Media Center',
      subtitle: 'Audio & video via Android Media3',
      category: 'Media',
      route: '/media',
      iconKey: 'media',
      defaultPinned: false,
      defaultSortOrder: 7,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'documents',
      title: 'Documents',
      subtitle: 'TXT, CSV, Markdown, PDF & office previews',
      category: 'Documents',
      route: '/documents',
      iconKey: 'documents',
      defaultPinned: false,
      defaultSortOrder: 8,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'expenses',
      title: 'Expenses',
      subtitle: 'Offline finance log & CSV export',
      category: 'Finance',
      route: '/tools/expenses',
      iconKey: 'finance',
      defaultPinned: false,
      defaultSortOrder: 9,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'calculator',
      title: 'Calculator',
      subtitle: 'Scientific & history calculator',
      category: 'Utilities',
      route: '/tools/calculator',
      iconKey: 'calculator',
      defaultPinned: false,
      defaultSortOrder: 10,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'file_manager',
      title: 'File Manager',
      subtitle: 'Sandbox files, mini-apps & storage breakdown',
      category: 'Utilities',
      route: '/files',
      iconKey: 'files',
      defaultPinned: false,
      defaultSortOrder: 11,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'communication',
      title: 'Communication',
      subtitle: 'Dialer, SMS, WhatsApp & trusted contacts',
      category: 'Connect',
      route: '/communication',
      iconKey: 'communication',
      defaultPinned: false,
      defaultSortOrder: 12,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'ai_center',
      title: 'AI Center',
      subtitle: 'Local LLM providers & opt-in cloud endpoints',
      category: 'AI',
      route: '/ai',
      iconKey: 'ai',
      defaultPinned: false,
      defaultSortOrder: 13,
      offlineReady: true,
    ),
    BuiltInModuleDefinition(
      id: 'maps',
      title: 'Maps & Explore',
      subtitle: 'OpenStreetMap, saved places & external nav',
      category: 'Explore',
      route: '/maps',
      iconKey: 'maps',
      defaultPinned: false,
      defaultSortOrder: 14,
      offlineReady: false,
    ),
  ];

  /// Ensures all built-in modules exist in SQLite without altering user pins,
  /// hidden state, or custom sort orders on subsequent launches.
  static Future<void> ensureSeeded(AppDatabase db) async {
    final existing = await db.getAllDashboardModules();
    final existingIds = existing.map((m) => m.id).toSet();
    final now = DateTime.now().toUtc();

    for (final mod in builtInModules) {
      if (!existingIds.contains(mod.id)) {
        await db.upsertDashboardModule(
          DashboardModulesCompanion.insert(
            id: mod.id,
            title: mod.title,
            subtitle: mod.subtitle,
            category: mod.category,
            route: mod.route,
            iconKey: mod.iconKey,
            isPinned: Value(mod.defaultPinned),
            isHidden: const Value(false),
            sortOrder: Value(mod.defaultSortOrder),
            isBuiltIn: const Value(true),
            offlineReady: Value(mod.offlineReady),
            updatedAt: now,
          ),
        );
      }
    }
  }

  /// Resolves a consistent outlined Material icon for [iconKey].
  static IconData iconForKey(String iconKey) {
    return switch (iconKey) {
      'store' => Icons.storefront_outlined,
      'converter' => Icons.swap_horiz_rounded,
      'pdf' => Icons.picture_as_pdf_outlined,
      'image' => Icons.tune_rounded,
      'notes' => Icons.sticky_note_2_outlined,
      'calendar' => Icons.calendar_month_outlined,
      'browser' => Icons.public_outlined,
      'media' => Icons.play_circle_outline_rounded,
      'documents' => Icons.description_outlined,
      'finance' => Icons.account_balance_wallet_outlined,
      'calculator' => Icons.calculate_outlined,
      'files' => Icons.folder_outlined,
      'communication' => Icons.chat_bubble_outline_rounded,
      'ai' => Icons.auto_awesome_outlined,
      'maps' => Icons.map_outlined,
      'miniapp' => Icons.widgets_outlined,
      _ => Icons.apps_rounded,
    };
  }
}
