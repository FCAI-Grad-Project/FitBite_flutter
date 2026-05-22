import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class WaterService {
  final String _base = ApiConstants.baseUrl;

  String _fmt(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  bool _ok(int code) => code >= 200 && code < 300;

  int? _parse(String body) {
    try {
      final data = jsonDecode(body)['data'];
      if (data == null) return null;
      return (data['water_ml'] as num?)?.toInt();
    } catch (_) {
      return null;
    }
  }

  /// GET /api/logs/{date}/water → current total in ml, or 0 on failure.
  Future<int> getWaterForDate(DateTime date) async {
    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/logs/${_fmt(date)}/water'));
      debugPrint('getWater ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) return _parse(r.body) ?? 0;
    } catch (e) {
      debugPrint('WaterService.getWater: $e');
    }
    return 0;
  }

  /// POST /api/logs/{date}/water {"water_ml": amount}
  /// Returns the new total from the response, or null on failure.
  Future<int?> addWater(DateTime date, int amount) async {
    try {
      final r = await ApiClient.post(
        Uri.parse('$_base/api/logs/${_fmt(date)}/water'),
        body: jsonEncode({'water_ml': amount}),
      );
      debugPrint('addWater ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) return _parse(r.body);
    } catch (e) {
      debugPrint('WaterService.addWater: $e');
    }
    return null;
  }

  /// DELETE /api/logs/{date}/water {"water_ml": amount}
  /// Returns the new total from the response, or null on failure.
  Future<int?> removeWater(DateTime date, int amount) async {
    try {
      final r = await ApiClient.deleteWithBody(
        Uri.parse('$_base/api/logs/${_fmt(date)}/water'),
        body: jsonEncode({'water_ml': amount}),
      );
      debugPrint('removeWater ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) return _parse(r.body);
    } catch (e) {
      debugPrint('WaterService.removeWater: $e');
    }
    return null;
  }
}
