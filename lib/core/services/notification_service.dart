import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'device_service.dart';
import '../../features/profile/models/app_settings.dart';
import '../../features/profile/services/settings_service.dart';
import '../../features/profile/services/profile_service.dart' show ProfileService2;
import '../../features/nutration/screens/nutrationHome.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  /// Assigned to `MaterialApp.navigatorKey` so a tapped notification can
  /// navigate without needing a `BuildContext` of its own — the FCM
  /// callbacks that receive the tap run outside the widget tree.
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'fitbite_reminders',
    'FitBite Reminders',
    description: 'Meal and water reminders',
    importance: Importance.high,
  );

  // Notification IDs for the four daily reminders
  static const int _breakfastId = 100;
  static const int _lunchId = 101;
  static const int _dinnerId = 102;
  static const int _waterId = 103;

  // ── Initialisation ────────────────────────────────────────────────────────

  /// Fast, non-interactive setup that must complete before `runApp()` so the
  /// background message handler and notification channel are registered in
  /// time. Deliberately excludes anything that can block on user
  /// interaction (see [requestPermissionAndRegister]) so app startup never
  /// waits on a system dialog behind the splash screen.
  static Future<void> initialize() async {
    if (kIsWeb) return;

    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(const InitializationSettings(android: androidInit));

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

    // Tapped while the app was in the background.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Tapped while the app was fully terminated — the message that actually
    // launched the process, so it isn't delivered through onMessageOpenedApp.
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) _handleNotificationTap(initialMessage);
  }

  /// All current reminder/notification types just need to bring the user
  /// into the app; there's no per-notification deep link target yet, so
  /// route everything to Home rather than building unused navigation for
  /// data payloads nothing currently sends.
  static void _handleNotificationTap(RemoteMessage message) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  /// Requests the notification permission (shows a system dialog on
  /// Android 13+/iOS) and registers the FCM token. Called once the app's
  /// own UI is already on screen, so the permission prompt never blocks
  /// startup behind the splash screen.
  static Future<void> requestPermissionAndRegister() async {
    if (kIsWeb) return;

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) DeviceService.registerToken(token);
    });

    FirebaseMessaging.instance.onTokenRefresh.listen(
      DeviceService.registerToken,
    );
  }

  static Future<String?> getToken() async {
    if (kIsWeb) return null;
    return FirebaseMessaging.instance.getToken();
  }

  // ── Reminder scheduling ───────────────────────────────────────────────────

  /// Fetches the user's settings from the server and applies them. If the
  /// fetch fails, leaves whatever reminders are already scheduled alone —
  /// `getSettings()` throwing must never be treated as "user disabled
  /// notifications," which would otherwise wipe real reminders on a
  /// transient network/auth hiccup at every app open.
  static Future<void> applyFromServer() async {
    try {
      final settings = await SettingsService().getSettings();
      await applySettings(settings);
    } catch (e) {
      debugPrint('NotificationService: applyFromServer failed: $e');
    }
  }

  /// Resolves tz.local to the user's actual IANA zone (stored from setup's
  /// country picker) instead of leaving it at the package default of UTC.
  /// Without this, _scheduleDaily's daily recurrence was anchored to a
  /// fixed UTC hour/minute — equivalent to local time only in zones with
  /// no DST; anywhere that observes DST, reminders would drift by an hour
  /// relative to the wall-clock time the user picked after the next
  /// transition.
  static Future<void> _ensureLocalTimeZone() async {
    try {
      final profile = await ProfileService2().getProfile();
      final tzName = profile.profile.timeZone;
      if (tzName != null && tzName.isNotEmpty) {
        tz.setLocalLocation(tz.getLocation(tzName));
      }
    } catch (e, s) {
      // Silently leaving tz.local at its previous value (package default is
      // UTC) means every reminder below gets scheduled against the wrong
      // wall-clock time with no visible symptom other than "it never fires
      // when expected" — surface it instead of swallowing it.
      debugPrint('NotificationService: failed to resolve local timezone: $e');
      FirebaseCrashlytics.instance.recordError(e, s, fatal: false);
    }
  }

  /// Cancels all reminders then re-schedules based on [s].
  static Future<void> applySettings(AppSettings s) async {
    await cancelAllReminders();

    if (!s.notificationsEnabled) return;

    await _ensureLocalTimeZone();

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
  ///
  /// Each cancellation is attempted independently and failures are ignored:
  /// on Android, `cancel()` reads a JSON cache of scheduled notifications
  /// from SharedPreferences, and stale/incompatible cache data (e.g. left
  /// over from before a flutter_local_notifications version bump) makes the
  /// plugin throw "Missing type parameter" instead of cancelling. That's a
  /// native plugin/cache problem, not something the caller (e.g. logout)
  /// should fail over.
  static Future<void> cancelAllReminders() async {
    for (final id in [_breakfastId, _lunchId, _dinnerId, _waterId]) {
      try {
        await _local.cancel(id);
      } catch (_) {}
    }
  }

  /// Schedules [id] to fire daily at [time] (format "HH:mm").
  static Future<void> _scheduleDaily(
    int id,
    String title,
    String body,
    String time,
  ) async {
    final parts = time.split(':');
    final hour = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

    // Build directly in tz.local (resolved to the user's real IANA zone by
    // _ensureLocalTimeZone) so matchDateTimeComponents.time recurs at the
    // same local wall-clock time across DST transitions, instead of a
    // fixed UTC hour/minute that only happens to line up with local time
    // in zones with no DST.
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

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
    } catch (e) {
      // Exact alarms not permitted (Android 12+ permission not granted);
      // fall back to inexact so the reminder still fires approximately on time.
      debugPrint('NotificationService: exact schedule failed for id=$id: $e');
      try {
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
      } catch (e2, s2) {
        // If even the inexact fallback throws, this reminder silently never
        // gets scheduled at all with no other visible symptom — this was
        // previously swallowed entirely, making that failure mode
        // undiagnosable.
        debugPrint('NotificationService: inexact schedule also failed for id=$id: $e2');
        FirebaseCrashlytics.instance.recordError(e2, s2, fatal: false);
      }
    }
  }
}
