import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local reminders scheduled on this phone. Nothing is sent anywhere.
class Reminders {
  Reminders._();

  static const _weeklyReviewId = 1;
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Sunday 7 PM, every week: "review what your kids watched". Returns false if the phone
  /// said no to notifications or they aren't available (tests, unsupported platforms).
  static Future<bool> setWeeklyReview(bool on) async {
    try {
      await _init();
      if (!on) {
        await _plugin.cancel(id: _weeklyReviewId);
        return true;
      }
      final granted = await _requestPermission();
      if (!granted) return false;
      await _plugin.zonedSchedule(
        id: _weeklyReviewId,
        title: 'Weekly review',
        body: 'Take five minutes to look through what your kids watched on YouTube Kids this week.',
        scheduledDate: nextSundayEvening(tz.TZDateTime.now(tz.local)),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'weekly_review',
            'Weekly review',
            channelDescription: 'A Sunday reminder to review what your kids watched',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact is fine for a weekly nudge and needs no exact-alarm permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      return true;
    } on Exception catch (e) {
      debugPrint('Reminders unavailable: $e');
      return false;
    }
  }

  static Future<bool> _requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return await ios.requestPermissions(alert: true, sound: true) ?? false;
    return false;
  }

  /// The next Sunday at 7 PM after [now] (a week out if it's already past 7 on a Sunday).
  static tz.TZDateTime nextSundayEvening(tz.TZDateTime now) {
    var at = tz.TZDateTime(now.location, now.year, now.month, now.day, 19);
    while (at.weekday != DateTime.sunday || !at.isAfter(now)) {
      at = at.add(const Duration(days: 1));
    }
    return at;
  }
}
