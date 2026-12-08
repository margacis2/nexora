import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';
import '../logging/nexora_logger.dart';

/// Manages the shared in-app notification center and Android local
/// notifications with per-module toggles and private lock-screen defaults.
class NotificationService {
  NotificationService({
    required AppDatabase database,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _db = database,
        _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final AppDatabase _db;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const List<String> configurableModules = [
    'calendar',
    'miniapp_store',
    'downloads',
    'sync',
    'system',
  ];

  /// Initializes timezone tables and local notifications plugin safely.
  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    if (!kIsWeb && Platform.isAndroid) {
      try {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        await _plugin.initialize(
          settings: const InitializationSettings(android: androidInit),
        );
      } catch (e) {
        NexoraLogger.warn(
          'Notifications',
          'Android notification plugin initialization skipped',
          e,
        );
      }
    }
    _initialized = true;
  }

  /// Requests Android 13+ notification runtime permission when supported.
  Future<bool> requestPermission() async {
    await initialize();
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await androidImpl?.requestNotificationsPermission() ?? false;
    } catch (e) {
      NexoraLogger.warn('Notifications', 'Permission request failed', e);
      return false;
    }
  }

  /// Checks whether notifications are enabled for [moduleId].
  Future<bool> isModuleEnabled(String moduleId) async {
    final val = await _db.getSetting('notif_enabled_$moduleId');
    return val != 'false';
  }

  /// Sets per-module notification preference.
  Future<void> setModuleEnabled(String moduleId, bool enabled) {
    return _db.setSetting('notif_enabled_$moduleId', enabled.toString());
  }

  /// Checks whether sensitive notification content may appear on lock screen.
  /// Defaults to `false` to protect user privacy.
  Future<bool> isLockScreenPreviewAllowed() async {
    final val = await _db.getSetting('notif_lockscreen_preview');
    return val == 'true';
  }

  Future<void> setLockScreenPreviewAllowed(bool allowed) {
    return _db.setSetting('notif_lockscreen_preview', allowed.toString());
  }

  /// Records a notification in the shared Notification Center and triggers
  /// a system notification on Android when enabled for [moduleId].
  Future<int?> notify({
    required String moduleId,
    required String title,
    required String body,
    String? route,
    bool showSystemNotification = true,
  }) async {
    final enabled = await isModuleEnabled(moduleId);
    if (!enabled) return null;

    final allowLockScreen = await isLockScreenPreviewAllowed();
    final rowId = await _db.insertNotification(
      moduleId: moduleId,
      title: title,
      body: body,
      route: route,
      showOnLockScreen: allowLockScreen,
    );

    if (showSystemNotification && !kIsWeb && Platform.isAndroid) {
      await initialize();
      try {
        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            'nexora_general',
            'NEXORA Alerts',
            channelDescription: 'Reminders, mini-app updates, and system alerts',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            visibility: allowLockScreen
                ? NotificationVisibility.public
                : NotificationVisibility.private,
          ),
        );
        await _plugin.show(
          id: rowId,
          title: title,
          body: body,
          notificationDetails: details,
          payload: route,
        );
      } catch (e) {
        NexoraLogger.warn('Notifications', 'Failed posting Android alert', e);
      }
    }
    return rowId;
  }

  /// Schedules a future reminder (e.g., Calendar event) when running on Android.
  Future<void> scheduleReminder({
    required int id,
    required String moduleId,
    required String title,
    required String body,
    required DateTime scheduledAt,
    String? route,
  }) async {
    final enabled = await isModuleEnabled(moduleId);
    if (!enabled) return;

    await _db.insertNotification(
      moduleId: moduleId,
      title: 'Scheduled: $title',
      body: body,
      route: route,
    );

    if (kIsWeb || !Platform.isAndroid) return;
    await initialize();
    if (scheduledAt.isBefore(DateTime.now())) return;
    try {
      final allowLockScreen = await isLockScreenPreviewAllowed();
      final tzDate = tz.TZDateTime.from(scheduledAt.toUtc(), tz.UTC);
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tzDate,
        title: title,
        body: body,
        payload: route,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'nexora_reminders',
            'NEXORA Reminders',
            channelDescription: 'Calendar and task reminders',
            importance: Importance.high,
            priority: Priority.high,
            visibility: allowLockScreen
                ? NotificationVisibility.public
                : NotificationVisibility.private,
          ),
        ),
      );
    } catch (e) {
      NexoraLogger.warn('Notifications', 'Failed scheduling reminder', e);
    }
  }
}
