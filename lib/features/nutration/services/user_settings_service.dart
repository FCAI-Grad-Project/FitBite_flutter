import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class UserSettings {
  final int cupSizeMl;
  final int waterGoalMl;
  final bool notifEnabled;
  final List<bool> notifDays;  // 7 elements: Mon–Sun
  final String notifTime;      // "HH:mm"

  const UserSettings({
    required this.cupSizeMl,
    required this.waterGoalMl,
    required this.notifEnabled,
    required this.notifDays,
    required this.notifTime,
  });

  static UserSettings get defaults => UserSettings(
        cupSizeMl: 250,
        waterGoalMl: 3000,
        notifEnabled: false,
        notifDays: List.filled(7, true),
        notifTime: '10:30',
      );

  UserSettings copyWith({
    int? cupSizeMl,
    int? waterGoalMl,
    bool? notifEnabled,
    List<bool>? notifDays,
    String? notifTime,
  }) =>
      UserSettings(
        cupSizeMl: cupSizeMl ?? this.cupSizeMl,
        waterGoalMl: waterGoalMl ?? this.waterGoalMl,
        notifEnabled: notifEnabled ?? this.notifEnabled,
        notifDays: notifDays ?? this.notifDays,
        notifTime: notifTime ?? this.notifTime,
      );
}

class UserSettingsService {
  final String _base = ApiConstants.baseUrl;

  bool _ok(int code) => code >= 200 && code < 300;

  // water_reminder_enabled lives on the general settings resource
  // (GET/PATCH /api/users/me/settings — shared with meal reminders and the
  // master notifications toggle). goal_ml/cup_size_ml are NOT part of that
  // resource's schema at all — they live on the dedicated
  // GET/PUT /api/users/me/water-settings endpoint. Sending them to the
  // general endpoint (as this used to) gets silently dropped by its Zod
  // schema, so cup size/goal never actually persisted.
  Future<UserSettings> getSettings() async {
    bool notifEnabled = false;
    int cupSizeMl = 250;
    int waterGoalMl = 3000;

    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/settings'));
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        notifEnabled = (data['water_reminder_enabled'] as bool?) ?? false;
      }
    } catch (_) {}

    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/water-settings'));
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        cupSizeMl = (data['cup_size_ml'] as num?)?.toInt() ?? 250;
        waterGoalMl = (data['goal_ml'] as num?)?.toInt() ?? 3000;
      }
    } catch (_) {}

    return UserSettings(
      cupSizeMl: cupSizeMl,
      waterGoalMl: waterGoalMl,
      notifEnabled: notifEnabled,
      notifDays: List.filled(7, true),
      notifTime: '10:30',
    );
  }

  /// PATCH /api/users/me/settings (water_reminder_enabled) +
  /// PUT /api/users/me/water-settings (goal_ml/cup_size_ml).
  ///
  /// Turning the water reminder on here also flips the master
  /// notifications_enabled switch on: NotificationService.applySettings
  /// gates every reminder (meal and water) behind that master flag, which
  /// only Profile's "Notification Settings" screen otherwise exposes. Without
  /// this, enabling "Water Reminders" from here would silently do nothing
  /// if the user had never visited that other screen — the exact
  /// "not synced" symptom this fixes. Turning it off only touches the
  /// water-specific flag, since other reminder types may still be wanted.
  Future<UserSettings?> saveSettings(UserSettings settings) async {
    bool ok = true;

    try {
      final body = <String, dynamic>{'water_reminder_enabled': settings.notifEnabled};
      if (settings.notifEnabled) body['notifications_enabled'] = true;
      final r = await ApiClient.patch(
        Uri.parse('$_base/api/users/me/settings'),
        body: jsonEncode(body),
      );
      if (!_ok(r.statusCode)) ok = false;
    } catch (_) {
      ok = false;
    }

    int cupSizeMl = settings.cupSizeMl;
    int waterGoalMl = settings.waterGoalMl;
    try {
      final r = await ApiClient.put(
        Uri.parse('$_base/api/users/me/water-settings'),
        body: jsonEncode({
          'goal_ml': settings.waterGoalMl,
          'cup_size_ml': settings.cupSizeMl,
        }),
      );
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        cupSizeMl = (data['cup_size_ml'] as num?)?.toInt() ?? settings.cupSizeMl;
        waterGoalMl = (data['goal_ml'] as num?)?.toInt() ?? settings.waterGoalMl;
      } else {
        ok = false;
      }
    } catch (_) {
      ok = false;
    }

    if (!ok) return null;
    return UserSettings(
      cupSizeMl: cupSizeMl,
      waterGoalMl: waterGoalMl,
      notifEnabled: settings.notifEnabled,
      notifDays: settings.notifDays,
      notifTime: settings.notifTime,
    );
  }
}
