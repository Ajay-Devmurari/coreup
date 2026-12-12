import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../app/app_constants.dart';
import 'settings_store.dart';

class ReminderService {
  ReminderService._();

  static const int _dailyId = 1001;
  static const int _testId = 1002;
  static const String _channelId = 'coreup_daily_reminder_v2';
  static const String _channelName = 'Daily Workout Reminder';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static String? _lastError;
  static final ValueNotifier<bool> notificationsAllowed =
      ValueNotifier<bool>(true);
  static final ValueNotifier<bool> exactAllowed = ValueNotifier<bool>(true);

  static bool get isReady => _initialized;
  static String? get lastError => _lastError;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Daily reminder to keep your workout streak alive',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwin = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: android,
        iOS: darwin,
        macOS: darwin,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
      _lastError = null;
      await refreshAllStatuses();
      await syncFromSettings();
    } catch (e) {
      _lastError = e.toString();
      debugPrint('ReminderService init skipped: $e');
    }
  }

  static Future<void> refreshAllStatuses() async {
    if (!_initialized) return;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) {
        notificationsAllowed.value = true;
        exactAllowed.value = true;
        return;
      }
      notificationsAllowed.value =
          await android.areNotificationsEnabled() ?? true;
      exactAllowed.value =
          await android.canScheduleExactNotifications() ?? true;
    } catch (_) {}
  }

  static Future<bool> refreshExactStatus() async {
    await refreshAllStatuses();
    return exactAllowed.value;
  }

  static Future<bool> requestPermission() async {
    if (!_initialized) await init();
    if (!_initialized) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        await refreshAllStatuses();
        return granted ?? notificationsAllowed.value;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        notificationsAllowed.value = granted ?? false;
        return notificationsAllowed.value;
      }
      return true;
    } catch (e) {
      _lastError = e.toString();
      return false;
    }
  }

  static Future<void> openNotificationSettings() async {
    if (!_initialized) await init();
    if (!_initialized) return;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.openAppNotificationSettings();
    } catch (_) {}
  }

  static Future<bool> requestExactPermission() async {
    if (!_initialized) await init();
    if (!_initialized) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return true;
      final granted = await android.requestExactAlarmsPermission() ?? false;
      await refreshAllStatuses();
      await syncFromSettings();
      return granted || exactAllowed.value;
    } catch (e) {
      _lastError = e.toString();
      return false;
    }
  }

  static DateTime nextTrigger(int hour, int minute, {DateTime? from}) {
    final now = from ?? DateTime.now();
    var target = DateTime(now.year, now.month, now.day, hour, minute);
    if (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target;
  }

  /// Human-readable next occurrence summary, e.g. `Today • in 2h 15m`.
  static ({String dayLabel, String inLabel}) nextCountdown(
    int hour,
    int minute, {
    DateTime? from,
  }) {
    final now = from ?? DateTime.now();
    final next = nextTrigger(hour, minute, from: now);
    final diff = next.difference(now);
    final totalMin = ((diff.inSeconds + 59) ~/ 60).clamp(1, 24 * 60);
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    final sameDay = next.year == now.year &&
        next.month == now.month &&
        next.day == now.day;
    final dayLabel = sameDay ? 'Today' : 'Tomorrow';
    final inLabel = h > 0 ? (m > 0 ? '${h}h ${m}m' : '${h}h') : '${m}m';
    return (dayLabel: dayLabel, inLabel: inLabel);
  }

  static Future<bool> sendTestNotification() async {
    if (!_initialized) await init();
    if (!_initialized) return false;
    try {
      await _plugin.show(
        id: _testId,
        title: '${AppConstants.appName} — Notifications active!',
        body: 'Your daily home workout reminder is ready.',
        notificationDetails: _details,
      );
      _lastError = null;
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('Test notification skipped: $e');
      return false;
    }
  }

  static Future<bool> syncFromSettings() async {
    if (!_initialized) return false;
    try {
      if (!SettingsStore.reminderEnabled.value) {
        await _plugin.cancel(id: _dailyId);
        _lastError = null;
        return true;
      }

      final hour = SettingsStore.reminderHour.value;
      final minute = SettingsStore.reminderMinute.value;
      final localTarget = nextTrigger(hour, minute);
      final utc = localTarget.toUtc();
      final scheduled = tz.TZDateTime.utc(
        utc.year,
        utc.month,
        utc.day,
        utc.hour,
        utc.minute,
      );

      final canExact = await refreshExactStatus();
      await _plugin.zonedSchedule(
        id: _dailyId,
        title: '${AppConstants.appName} — Time to move!',
        body: '10-15 minutes at home keeps your streak going.',
        scheduledDate: scheduled,
        notificationDetails: _details,
        androidScheduleMode: canExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      _lastError = null;
      return true;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('Reminder schedule skipped: $e');
      return false;
    }
  }
}
