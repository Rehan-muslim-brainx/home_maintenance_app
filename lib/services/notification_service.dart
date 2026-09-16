import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Low-level local notification wrapper (permissions + schedule/cancel).
///
/// Keep this free of domain logic — use [ReminderScheduler] for that.
class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'home_maintenance_reminders';
  static const String channelName = 'Home Reminders';
  static const String channelDescription =
      'Maintenance, home task, and warranty reminders';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get isInitialized => _initialized;

  /// Initializes the plugin and local timezone database.
  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (_) {
      // Unknown IANA id or plugin unavailable — UTC keeps scheduling safe.
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.high,
      ),
    );

    _initialized = true;
  }

  /// Requests OS notification permission. Returns whether alerts are allowed.
  Future<bool> requestPermissions() async {
    await _ensureInitialized();

    if (kIsWeb) return false;

    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      // Exact alarms improve reliability for day-of reminders.
      await android?.requestExactAlarmsPermission();
      return granted ?? true;
    }

    return true;
  }

  /// Returns whether notifications appear enabled (best-effort).
  Future<bool> areNotificationsEnabled() async {
    await _ensureInitialized();

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? false;
    }

    // iOS does not expose a simple boolean on all plugin versions;
    // treat as unknown/false until the user enables via Settings.
    if (Platform.isIOS) {
      return false;
    }

    return false;
  }

  /// Schedules a one-shot notification at [when] (device local timezone).
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    String? payload,
  }) async {
    await _ensureInitialized();

    final scheduled = _toTz(when);
    final now = tz.TZDateTime.now(tz.local);
    if (!scheduled.isAfter(now)) {
      return;
    }

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    } catch (error, stackTrace) {
      // Exact alarms may be denied; fall back to inexact when possible.
      debugPrint('Exact schedule failed, retrying inexact: $error\n$stackTrace');
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
    }
  }

  /// Cancels every pending notification scheduled by this app.
  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAll();
  }

  Future<void> cancel(int id) async {
    await _ensureInitialized();
    await _plugin.cancel(id);
  }

  /// Pending one-shot notifications (for diagnostics / tests).
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async {
    await _ensureInitialized();
    return _plugin.pendingNotificationRequests();
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) await init();
  }

  tz.TZDateTime _toTz(DateTime when) {
    final local = when.isUtc ? when.toLocal() : when;
    return tz.TZDateTime(
      tz.local,
      local.year,
      local.month,
      local.day,
      local.hour,
      local.minute,
      local.second,
    );
  }
}
