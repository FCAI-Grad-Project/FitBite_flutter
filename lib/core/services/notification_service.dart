import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'device_service.dart';
import '../../features/settings/models/app_settings.dart';
import '../../features/settings/services/settings_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM background: ${message.notification?.title}');
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'fitbite_reminders',
    'FitBite Reminders',
    description: 'Meal and water reminders',
    importance: Importance.high,
  );

  // Notification IDs for the four daily reminders
  static const int _breakfastId = 100;
  static const int _lunchId    = 101;
  static const int _dinnerId   = 102;
  static const int _waterId    = 103;

  // ── Initialisation ────────────────────────────────────────────────────────

  static Future<void> initialize() async {
    if (kIsWeb) return;

    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(
      const InitializationSettings(android: androidInit),
    );

    // Initialise timezone database (location resolved per-call via UTC offset)
    tz.initializeTimeZones();

    // Foreground FCM message handler
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;
      _local.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    });

    // Register FCM token with backend
    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) DeviceService.registerToken(token);
    });

    FirebaseMessaging.instance.onTokenRefresh.listen(DeviceService.registerToken);
  }

  static Future<String?> getToken() async {
    if (kIsWeb) return null;
    return FirebaseMessaging.instance.getToken();
  }

  // ── Reminder scheduling ───────────────────────────────────────────────────

  /// Fetches the user's settings from the server and applies them.
  static Future<void> applyFromServer() async {
    try {
      final settings = await SettingsService().getSettings();
      await applySettings(settings);
    } catch (e) {
      debugPrint('NotificationService.applyFromServer error: $e');
    }
  }

  /// Cancels all reminders then re-schedules based on [s].
  static Future<void> applySettings(AppSettings s) async {
    await cancelAllReminders();

    if (!s.notificationsEnabled) return;

    if (s.mealRemindersEnabled) {
      await _scheduleDaily(
        _breakfastId,
        'Breakfast Time',
        "Time for breakfast! Start your day right.",
        s.breakfastTime,
      );
      await _scheduleDaily(
        _lunchId,
        'Lunch Time',
        "Time for lunch! Keep your energy up.",
        s.lunchTime,
      );
      await _scheduleDaily(
        _dinnerId,
        'Dinner Time',
        "Time for dinner! Wrap up your day well.",
        s.dinnerTime,
      );
    }

    if (s.waterReminderEnabled) {
      await _scheduleDaily(
        _waterId,
        'Hydration Reminder',
        "Don't forget to drink water!",
        '12:00',
      );
    }
  }

  /// Cancels all four reminder slots.
  static Future<void> cancelAllReminders() async {
    await _local.cancel(_breakfastId);
    await _local.cancel(_lunchId);
    await _local.cancel(_dinnerId);
    await _local.cancel(_waterId);
  }

  /// Schedules [id] to fire daily at [time] (format "HH:mm").
  static Future<void> _scheduleDaily(
    int id,
    String title,
    String body,
    String time,
  ) async {
    final parts = time.split(':');
    final hour   = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

    // Dart's DateTime.now() is already in the device's local timezone.
    // Convert the target local time to UTC so TZDateTime can represent it.
    final now = DateTime.now();
    var localTarget = DateTime(now.year, now.month, now.day, hour, minute);
    if (localTarget.isBefore(now)) {
      localTarget = localTarget.add(const Duration(days: 1));
    }
    final scheduled = tz.TZDateTime.from(localTarget.toUtc(), tz.UTC);

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channel.id,
        _channel.name,
        channelDescription: _channel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    try {
      await _local.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('NotificationService: "$title" scheduled daily at $time');
    } catch (_) {
      // Exact alarms not permitted (Android 12+ permission not granted);
      // fall back to inexact so the reminder still fires approximately on time.
      await _local.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexact,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('NotificationService: "$title" scheduled (inexact) at $time');
    }
  }
}
