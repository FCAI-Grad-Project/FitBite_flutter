import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../../profile/services/settings_service.dart' show SettingsService;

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

  factory UserSettings.fromJson(Map<String, dynamic> j) {
    return UserSettings(
      cupSizeMl:    (j['water_cup_size_ml'] as num?)?.toInt() ?? 250,
      waterGoalMl:  (j['water_goal_ml']     as num?)?.toInt() ?? 3000,
      notifEnabled: (j['water_reminder_enabled'] as bool?) ?? false,
      notifDays:    List.filled(7, true),
      notifTime:    '10:30',
    );
  }

  Map<String, dynamic> toJson() => {
        'water_cup_size_ml':      cupSizeMl,
        'water_goal_ml':          waterGoalMl,
        'water_reminder_enabled': notifEnabled,
      };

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

  // Fetched independently by the dashboard and the settings screen. Cached
  // only on a real successful response (never the `defaults` fallback used
  // on error, so a transient failure can't poison the cache) and invalidated
  // on save.
  static UserSettings? _cached;

  static void clearCache() => _cached = null;

  bool _ok(int code) => code >= 200 && code < 300;

  /// GET /api/users/me/settings
  Future<UserSettings> getSettings() async {
    final cached = _cached;
    if (cached != null) return cached;

    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/settings'));
      debugPrint('getSettings ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        final settings = UserSettings.fromJson(data);
        _cached = settings;
        return settings;
      }
    } catch (e) {
      debugPrint('UserSettingsService.getSettings: $e');
    }
    return UserSettings.defaults;
  }

  /// PATCH /api/users/me/settings
  Future<UserSettings?> saveSettings(UserSettings settings) async {
    try {
      final r = await ApiClient.patch(
        Uri.parse('$_base/api/users/me/settings'),
        body: jsonEncode(settings.toJson()),
      );
      debugPrint('saveSettings ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        // PATCH response may nest the settings object under a 'settings' key
        final inner = data['settings'] as Map<String, dynamic>? ?? data;
        final updated = UserSettings.fromJson(inner);
        _cached = updated;
        // See SettingsService.updateSettings — same cross-module cache
        // duplication of /me/settings, other direction.
        SettingsService.clearCache();
        return updated;
      }
    } catch (e) {
      debugPrint('UserSettingsService.saveSettings: $e');
    }
    return null;
  }
}
