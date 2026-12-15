import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class TrainingNotifications {
  static final instance = TrainingNotifications();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> initialize() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    final zone = await const MethodChannel('neurofit/device')
        .invokeMethod<String>('timezone');
    if (zone != null) tz.setLocalLocation(tz.getLocation(zone));
    await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false)));
    _ready = true;
  }

  Future<bool> permission() async {
    await initialize();
    return await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission() ??
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, sound: true, badge: true) ??
        true;
  }

  Future<void> rest(DateTime end) async {
    await initialize();
    await _plugin.cancel(9000);
    if (!end.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
        9000,
        'Rest finished',
        'Ready for your next set',
        tz.TZDateTime.from(end, tz.local),
        const NotificationDetails(
            android: AndroidNotificationDetails('rest', 'Rest timer',
                importance: Importance.high, priority: Priority.high),
            iOS: DarwinNotificationDetails()),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime);
  }

  Future<void> weekly(int weekday, int hour, int minute, String name) async {
    await initialize();
    var date = tz.TZDateTime(tz.local, DateTime.now().year,
        DateTime.now().month, DateTime.now().day, hour, minute);
    while (
        date.weekday != weekday || !date.isAfter(tz.TZDateTime.now(tz.local))) {
      date = date.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
        9100 + weekday,
        'NeuroFit workout',
        name,
        date,
        const NotificationDetails(
            android:
                AndroidNotificationDetails('workouts', 'Workout reminders'),
            iOS: DarwinNotificationDetails()),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime);
  }

  Future<void> cancelReminders() async {
    await initialize();
    for (var day = 1; day <= 7; day++) {
      await _plugin.cancel(9100 + day);
    }
  }
}
