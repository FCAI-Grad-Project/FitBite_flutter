import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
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
      } catch (_) {
        if (attempt < 3) {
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
