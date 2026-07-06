import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../../nutration/services/user_settings_service.dart' show UserSettingsService;
import '../models/app_settings.dart';

class SettingsService {
  static const String _base = ApiConstants.baseUrl;

  // Distinct class from nutration/services/user_settings_service.dart's
  // UserSettingsService, but hits the same /api/users/me/settings endpoint.
  // Cached self-contained (only on real success, never the `defaults`
  // error-fallback) and invalidated on this class's own updateSettings.
  static AppSettings? _cached;

  static void clearCache() => _cached = null;

  Future<AppSettings> getSettings() async {
    final cached = _cached;
    if (cached != null) return cached;

    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/users/me/settings'));
      if (r.statusCode >= 200 && r.statusCode < 300) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        final settings = AppSettings.fromJson(data);
        _cached = settings;
        return settings;
      }
    } catch (_) {}
    return AppSettings.defaults;
  }

  Future<AppSettings?> updateSettings(AppSettings settings) async {
    try {
      final r = await ApiClient.patch(
        Uri.parse('$_base/api/users/me/settings'),
        body: jsonEncode(settings.toJson()),
      );
      if (r.statusCode >= 200 && r.statusCode < 300) {
        final json = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        final inner = json['settings'] as Map<String, dynamic>? ?? json;
        final updated = AppSettings.fromJson(inner);
        _cached = updated;
        // UserSettingsService (nutration module) duplicates this same
        // /me/settings resource behind its own static cache for Home's
        // dashboard. Without this, Home kept showing pre-update water/
        // notification settings until logout cleared every cache.
        UserSettingsService.clearCache();
        return updated;
      }
    } catch (_) {}
    return null;
  }
}
