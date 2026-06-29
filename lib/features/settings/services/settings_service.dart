import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/app_settings.dart';

class SettingsService {
  static const String _base = ApiConstants.baseUrl;

  Future<AppSettings> getSettings() async {
    try {
      final r = await ApiClient.get(
        Uri.parse('$_base/api/users/me/settings'),
      );
      debugPrint('SettingsService.getSettings ${r.statusCode}');
      if (r.statusCode >= 200 && r.statusCode < 300) {
        final data = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        return AppSettings.fromJson(data);
      }
    } catch (e) {
      debugPrint('SettingsService.getSettings error: $e');
    }
    return AppSettings.defaults;
  }

  Future<AppSettings?> updateSettings(AppSettings settings) async {
    try {
      final r = await ApiClient.patch(
        Uri.parse('$_base/api/users/me/settings'),
        body: jsonEncode(settings.toJson()),
      );
      debugPrint('SettingsService.updateSettings ${r.statusCode}');
      if (r.statusCode >= 200 && r.statusCode < 300) {
        final json = jsonDecode(r.body)['data'] as Map<String, dynamic>;
        final inner = json['settings'] as Map<String, dynamic>? ?? json;
        return AppSettings.fromJson(inner);
      }
    } catch (e) {
      debugPrint('SettingsService.updateSettings error: $e');
    }
    return null;
  }
}
