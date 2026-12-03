import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Platform-safe local notification scheduler for appointments, birthdays,
/// vaccine boosters, and daily reminders (Android & Windows active; Web guarded).
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
    } catch (_) {
      // Ignore if time zones were already initialized.
    }

    if (kIsWeb) {
      // Avoid browser permission prompts on cold boot; schedule calls no-op safely.
      _initialized = true;
      return;
    }

    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const windowsSettings = WindowsInitializationSettings(
        appName: 'Cozy Pixel RPG Life OS',
        appUserModelId: 'Com.CozyRpg.LifeOs',
        guid: 'b8a1c6d2-71c4-4f88-9b7a-3d21e4f0a812',
      );
      const settings = InitializationSettings(
        android: androidSettings,
        windows: windowsSettings,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Graceful fallback in headless tests or unsupported desktop environments.
      _initialized = false;
    }
  }

  /// Deterministic positive 31-bit notification ID derived from a document ID.
  int notificationIdForKey(String key) => key.hashCode & 0x7fffffff;

  /// Schedules a local notification at [scheduledAt] (minus [notifyBeforeMins]).
  Future<void> scheduleReminder({
    required String eventKey,
    required String title,
    required String body,
    required DateTime scheduledAt,
    int notifyBeforeMins = 60,
    bool yearlyRecurring = false,
  }) async {
    if (!_initialized) {
      await initialize();
    }
    if (kIsWeb || !_initialized) return;

    final fireAt = scheduledAt.subtract(Duration(minutes: notifyBeforeMins));
    if (fireAt.isBefore(DateTime.now())) return;

    try {
      final tzDate = tz.TZDateTime.from(fireAt, tz.local);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'cozy_rpg_reminders',
          'Guild Chronicle Reminders',
          channelDescription:
              'Reminders for appointments, birthdays, and vaccine boosters.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      );

      await _plugin.zonedSchedule(
        id: notificationIdForKey(eventKey),
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: yearlyRecurring
            ? DateTimeComponents.dateAndTime
            : null,
      );
    } catch (_) {
      // Keep app mutations offline-safe even if platform scheduling isn't ready.
    }
  }

  Future<void> cancelReminder(String eventKey) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(id: notificationIdForKey(eventKey));
    } catch (_) {
      // Ignore cancellation errors on platforms without active notification daemon.
    }
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
