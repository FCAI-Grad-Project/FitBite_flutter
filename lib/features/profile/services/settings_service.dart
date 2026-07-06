import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/app_settings.dart';

class SettingsService {
  static const String _base = ApiConstants.baseUrl;

  /// Throws on any failure (network error or non-2xx) instead of silently
  /// substituting [AppSettings.defaults] (all reminders off) — callers that
  /// reschedule notifications from this need to distinguish "user really
  /// has notifications off" from "couldn't reach the server," since the
  /// latter must never be treated as a request to cancel existing reminders.
  Future<AppSettings> getSettings() async {
    final r = await ApiClient.get(Uri.parse('$_base/api/users/me/settings'));
    if (r.statusCode >= 200 && r.statusCode < 300) {
      final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
      return AppSettings.fromJson(data);
    }
    throw Exception('Failed to load settings (${r.statusCode})');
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
        return AppSettings.fromJson(inner);
      }
    } catch (_) {}
    return null;
  }
}
