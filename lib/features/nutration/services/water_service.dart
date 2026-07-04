import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class WaterService {
  final String _base = ApiConstants.baseUrl;

  // getWaterForDate is called independently by the startup preload and the
  // dashboard cubit. addWater/removeWater already return the fresh total
  // from the server, so on success we just write that known-correct value
  // straight into the cache instead of invalidating and forcing a re-fetch.
  static final Map<String, int> _byDateCache = {};

  static void clearCache() => _byDateCache.clear();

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
    final key = _fmt(date);
    final cached = _byDateCache[key];
    if (cached != null) return cached;

    try {
      final r = await ApiClient.get(Uri.parse('$_base/api/logs/$key/water'));
      debugPrint('getWater ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final total = _parse(r.body) ?? 0;
        _byDateCache[key] = total;
        return total;
      }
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
      if (_ok(r.statusCode)) {
        final total = _parse(r.body);
        if (total != null) _byDateCache[_fmt(date)] = total;
        return total;
      }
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
      if (_ok(r.statusCode)) {
        final total = _parse(r.body);
        if (total != null) _byDateCache[_fmt(date)] = total;
        return total;
      }
    } catch (e) {
      debugPrint('WaterService.removeWater: $e');
    }
    return null;
  }
}
