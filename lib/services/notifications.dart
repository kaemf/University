import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/lesson.dart';

/// On-device notifications. No server / push service is used:
///  - reminders for upcoming pairs are scheduled locally;
///  - the "schedule changed" alert is fired from the background refresh.
class Notifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Kyiv'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    _ready = true;
  }

  static const _pairChannel = AndroidNotificationDetails(
    'pair_reminders',
    'Нагадування про пари',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _changeChannel = AndroidNotificationDetails(
    'schedule_changes',
    'Зміни в розкладі',
    importance: Importance.high,
    priority: Priority.high,
  );

  /// Schedules a reminder [minutesBefore] minutes before each lesson on the
  /// given date. Existing reminders are cleared first.
  static Future<void> scheduleDayReminders(
    DateTime date,
    List<Lesson> lessons, {
    int minutesBefore = 15,
  }) async {
    await init();
    await _plugin.cancelAll();
    for (var i = 0; i < lessons.length; i++) {
      final l = lessons[i];
      final hm = l.timeStart.split(':');
      if (hm.length != 2) continue;
      final start = DateTime(date.year, date.month, date.day,
          int.parse(hm[0]), int.parse(hm[1]));
      final fireAt = start.subtract(Duration(minutes: minutesBefore));
      if (fireAt.isBefore(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: i,
        title: '${l.subject} через $minutesBefore хв',
        body: '${l.type} · ${l.room} · ${l.timeStart}',
        scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
        notificationDetails:
            const NotificationDetails(android: _pairChannel),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  static Future<void> notifyScheduleChanged([String? body]) async {
    await init();
    await _plugin.show(
      id: 9999,
      title: 'Розклад змінився',
      body: body ?? 'Відкрийте застосунок, щоб переглянути оновлення',
      notificationDetails: NotificationDetails(
        android: _changeChannel,
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }
}
