import 'dart:convert';
import 'package:flutter/foundation.dart';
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

  factory UserSettings.fromJson(Map<String, dynamic> j) {
    List<bool> days = List.filled(7, true);
    final rawDays = j['notif_days'];
    if (rawDays is List) {
      days = rawDays.map((e) => e == true).toList();
      if (days.length != 7) days = List.filled(7, true);
    }
    return UserSettings(
      cupSizeMl: (j['cup_size_ml'] as num?)?.toInt() ?? 250,
      waterGoalMl: (j['water_goal_ml'] as num?)?.toInt() ?? 3000,
      notifEnabled: (j['notif_enabled'] as bool?) ?? false,
      notifDays: days,
      notifTime: (j['notif_time'] as String?) ?? '10:30',
    );
  }

  Map<String, dynamic> toJson() => {
        'cup_size_ml': cupSizeMl,
        'water_goal_ml': waterGoalMl,
        'notif_enabled': notifEnabled,
        'notif_days': notifDays,
        'notif_time': notifTime,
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

  bool _ok(int code) => code >= 200 && code < 300;

  /// GET /api/users/settings
  Future<UserSettings> getSettings() async {
    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/settings'));
      debugPrint('getSettings ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        return UserSettings.fromJson(data);
      }
    } catch (e) {
      debugPrint('UserSettingsService.getSettings: $e');
    }
    return UserSettings.defaults;
  }

  /// PUT /api/users/settings
  Future<UserSettings?> saveSettings(UserSettings settings) async {
    try {
      final r = await ApiClient.put(
        Uri.parse('$_base/api/users/settings'),
        body: jsonEncode(settings.toJson()),
      );
      debugPrint('saveSettings ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        return UserSettings.fromJson(data);
      }
    } catch (e) {
      debugPrint('UserSettingsService.saveSettings: $e');
    }
    return null;
  }
}
