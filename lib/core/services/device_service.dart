import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import '../constants/api_constants.dart';

class DeviceService {
  static const String _base = ApiConstants.baseUrl;

  static String get _platform {
    if (kIsWeb) return 'web';
    return Platform.isIOS ? 'ios' : 'android';
  }

  static Future<void> registerToken(String fcmToken) async {
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        await ApiClient.post(
          Uri.parse('$_base/api/devices/token'),
          body: jsonEncode({'token': fcmToken, 'platform': _platform}),
        );
        return;
      } catch (e) {
        // The first attempt always fires from main.dart before login (no
        // access_token yet) and is expected to fail — only worth surfacing
        // once retries are exhausted, since that means a logged-in session
        // never managed to register its push token at all.
        if (attempt == 3) {
          debugPrint('DeviceService: registerToken failed after 3 attempts: $e');
        } else {
          await Future.delayed(Duration(seconds: attempt * 5));
        }
      }
    }
  }

  static Future<void> unregisterToken(String fcmToken) async {
    try {
      await ApiClient.deleteWithBody(
        Uri.parse('$_base/api/devices/token'),
        body: jsonEncode({'token': fcmToken}),
      );
    } catch (_) {}
  }
}
