import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'api_client.dart';
import '../constants/api_constants.dart';

class DeviceService {
  static const String _base = ApiConstants.baseUrl;

  static Future<void> registerToken(String fcmToken) async {
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final r = await ApiClient.post(
          Uri.parse('$_base/api/devices/token'),
          body: jsonEncode({'token': fcmToken, 'platform': 'android'}),
        );
        debugPrint('DeviceService.registerToken ${r.statusCode}');
        return;
      } catch (e) {
        debugPrint('DeviceService.registerToken attempt $attempt error: $e');
        if (attempt < 3) {
          await Future.delayed(Duration(seconds: attempt * 5));
        }
      }
    }
  }

  static Future<void> unregisterToken(String fcmToken) async {
    try {
      final r = await ApiClient.deleteWithBody(
        Uri.parse('$_base/api/devices/token'),
        body: jsonEncode({'token': fcmToken}),
      );
      debugPrint('DeviceService.unregisterToken ${r.statusCode}');
    } catch (e) {
      debugPrint('DeviceService.unregisterToken error: $e');
    }
  }
}
