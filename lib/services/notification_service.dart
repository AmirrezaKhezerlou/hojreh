import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();

    _initialized = true;
  }

  static Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    String repeatType = 'none',
  }) async {
    try {
      await init();
      final scheduledTz = tz.TZDateTime.from(scheduledAt, tz.local);
      if (scheduledTz.isBefore(tz.TZDateTime.now(tz.local)) &&
          repeatType == 'none') {
        return;
      }

      DateTimeComponents? match;
      switch (repeatType) {
        case 'daily':
          match = DateTimeComponents.time;
          break;
        case 'weekly':
          match = DateTimeComponents.dayOfWeekAndTime;
          break;
        case 'monthly':
          match = DateTimeComponents.dayOfMonthAndTime;
          break;
        default:
          match = null;
      }

      await _plugin.zonedSchedule(
        id,
        title,
        body.isEmpty ? 'یادآور اپلیکیشن حجره' : body,
        scheduledTz,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'hojreh_reminders',
            'یادآورهای حجره',
            channelDescription: 'اعلان یادآورها و سررسید نسیه',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: match,
      );
    } catch (_) {
      // Ignore on unsupported platforms (e.g., headless tests/desktop).
    }
  }

  static Future<void> cancelReminder(int id) async {
    try {
      await init();
      await _plugin.cancel(id);
    } catch (_) {}
  }
}
