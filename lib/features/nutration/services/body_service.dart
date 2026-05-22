import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class BodyLogEntry {
  final String id;
  final double weightKg;
  final double heightCm;
  final double waistCm;
  final double bmi;
  final double rfm;
  final double lbmKg;
  final double bmr;
  final double tdee;
  final double ibwKg;

  const BodyLogEntry({
    required this.id,
    required this.weightKg,
    required this.heightCm,
    required this.waistCm,
    required this.bmi,
    required this.rfm,
    required this.lbmKg,
    required this.bmr,
    required this.tdee,
    required this.ibwKg,
  });

  factory BodyLogEntry.fromJson(Map<String, dynamic> j) => BodyLogEntry(
        id: (j['id'] as String?) ?? '',
        weightKg: (j['weight_kg'] as num).toDouble(),
        heightCm: (j['height_cm'] as num).toDouble(),
        waistCm: (j['waist_cm'] as num).toDouble(),
        bmi: (j['bmi'] as num?)?.toDouble() ?? 0,
        rfm: (j['rfm'] as num?)?.toDouble() ?? 0,
        lbmKg: (j['lbm_kg'] as num?)?.toDouble() ?? 0,
        bmr: (j['bmr'] as num?)?.toDouble() ?? 0,
        tdee: (j['tdee'] as num?)?.toDouble() ?? 0,
        ibwKg: (j['ibw_kg'] as num?)?.toDouble() ?? 0,
      );
}

class BodyService {
  final String _base = ApiConstants.baseUrl;

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool _ok(int code) => code >= 200 && code < 300;

  /// GET /api/logs/body?start_date=DATE&end_date=DATE&page=1&limit=1
  Future<BodyLogEntry?> getBodyForDate(DateTime date) async {
    try {
      final dateStr = _fmt(date);
      final uri = Uri.parse('$_base/api/logs/body').replace(queryParameters: {
        'start_date': dateStr,
        'end_date': dateStr,
        'page': '1',
        'limit': '1',
      });
      final r = await ApiClient.get(uri);
      debugPrint('getBody ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        final list = jsonDecode(r.body)['data']['data'] as List;
        if (list.isNotEmpty) {
          return BodyLogEntry.fromJson(list.first as Map<String, dynamic>);
        }
      }
    } catch (e) {
      debugPrint('BodyService.getBody: $e');
    }
    return null;
  }

  /// POST /api/logs/{date}/body
  Future<BodyLogEntry?> createBodyLog(
    DateTime date,
    double weightKg,
    double heightCm,
    double waistCm,
  ) async {
    try {
      final r = await ApiClient.post(
        Uri.parse('$_base/api/logs/${_fmt(date)}/body'),
        body: jsonEncode({
          'weight_kg': weightKg,
          'height_cm': heightCm,
          'waist_cm': waistCm,
        }),
      );
      debugPrint('createBody ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        return BodyLogEntry.fromJson(
            jsonDecode(r.body)['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('BodyService.createBody: $e');
    }
    return null;
  }

  /// PUT /api/logs/{date}/body/{id}
  Future<BodyLogEntry?> updateBodyLog(
    DateTime date,
    String id, {
    required double weightKg,
    required double heightCm,
    required double waistCm,
  }) async {
    try {
      final r = await ApiClient.put(
        Uri.parse('$_base/api/logs/${_fmt(date)}/body/$id'),
        body: jsonEncode({
          'weight_kg': weightKg,
          'height_cm': heightCm,
          'waist_cm': waistCm,
        }),
      );
      debugPrint('updateBody ${r.statusCode}: ${r.body}');
      if (_ok(r.statusCode)) {
        return BodyLogEntry.fromJson(
            jsonDecode(r.body)['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('BodyService.updateBody: $e');
    }
    return null;
  }

  /// DELETE /api/logs/{date}/body/{id}
  Future<bool> deleteBodyLog(DateTime date, String id) async {
    try {
      final r = await ApiClient.delete(
        Uri.parse('$_base/api/logs/${_fmt(date)}/body/$id'),
      );
      debugPrint('deleteBody ${r.statusCode}: ${r.body}');
      return _ok(r.statusCode);
    } catch (e) {
      debugPrint('BodyService.deleteBody: $e');
    }
    return false;
  }

  /// PUT if existingId is provided, POST otherwise.
  Future<BodyLogEntry?> saveBodyLog(
    DateTime date,
    double weightKg,
    double heightCm,
    double waistCm, {
    String? existingId,
  }) async {
    if (existingId != null && existingId.isNotEmpty) {
      return updateBodyLog(date, existingId,
          weightKg: weightKg, heightCm: heightCm, waistCm: waistCm);
    }
    return createBodyLog(date, weightKg, heightCm, waistCm);
  }
}
