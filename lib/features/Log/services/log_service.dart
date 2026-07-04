import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class LogService {
  final String baseUrl = ApiConstants.baseUrl;

  // getLogByDate is called independently by the dashboard, the daily-log
  // screen, and meal-detail screens — navigating between them re-fetched the
  // same day repeatedly. Cache per date string, invalidated whenever that
  // date's log is written to below.
  static final Map<String, Map<String, dynamic>> _logByDateCache = {};

  static void clearCache() => _logByDateCache.clear();

  String _fmt(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static const _validUnits = {'g','kg','oz','lb','ml','l','cup','tbsp','tsp','pcs','fl_oz'};

  String _normalizeUnit(String unit) {
    final u = unit.toLowerCase().trim();
    if (_validUnits.contains(u)) return u;
    if (u.contains('kg'))                          return 'kg';
    if (u.contains('fl_oz') || u.contains('floz')) return 'fl_oz';
    if (u.contains('tbsp'))                        return 'tbsp';
    if (u.contains('tsp'))                         return 'tsp';
    if (u.contains('cup'))                         return 'cup';
    if (u.contains('oz'))                          return 'oz';
    if (u.contains('lb'))                          return 'lb';
    if (u.contains('ml'))                          return 'ml';
    if (u == 'l' || u.contains('liter') || u.contains('litre')) return 'l';
    if (u.contains('pcs') || u.contains('piece'))  return 'pcs';
    if (u.contains('g'))                           return 'g';
    return 'g';
  }

  bool _isSuccess(int code) => code >= 200 && code < 300;

  // ── Meal Logging ──────────────────────────────────────────────

  Future<Map<String, dynamic>> logMealFromPlan(String planEntryId) async {
    final uri = Uri.parse("$baseUrl/api/logs/from-plan/$planEntryId");
    try {
      final response = await ApiClient.post(uri, body: '{}');
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error logging meal from plan: $e");
      throw Exception(e.toString());
    }
  }

  Future<Map<String, dynamic>> logMeal({
    required DateTime date,
    required String mealId,
    required String mealType,
    double portionMultiplier = 1.0,
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/meals");
    try {
      final response = await ApiClient.post(uri, body: jsonEncode({
        'meal_id': mealId,
        'meal_type': mealType,
        'portion_multiplier': portionMultiplier,
      }));
      if (!_isSuccess(response.statusCode)) {
        try {
          final res = jsonDecode(response.body) as Map<String, dynamic>;
          throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
        } catch (parseErr) {
          if (parseErr is Exception) rethrow;
          throw Exception("HTTP ${response.statusCode}");
        }
      }
      _logByDateCache.remove(_fmt(date));
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return res['data'] as Map<String, dynamic>? ?? {};
    } catch (e) {
      debugPrint("Error logging meal: $e");
      throw Exception(e.toString());
    }
  }

  Future<Map<String, dynamic>> updateLoggedMeal({
    required DateTime date,
    required String logMealId,
    required String mealType,
    required double portionMultiplier,
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/meals/$logMealId");
    try {
      final response = await ApiClient.put(uri, body: jsonEncode({
        'meal_type': mealType,
        'portion_multiplier': portionMultiplier,
      }));
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        _logByDateCache.remove(_fmt(date));
        return res['data'] as Map<String, dynamic>? ?? {};
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error updating logged meal: $e");
      throw Exception(e.toString());
    }
  }

  Future<void> deleteLoggedMeal({
    required DateTime date,
    required String logMealId,
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/meals/$logMealId");
    try {
      final response = await ApiClient.delete(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _logByDateCache.remove(_fmt(date));
    } catch (e) {
      debugPrint("Error deleting logged meal: $e");
      throw Exception(e.toString());
    }
  }

  // ── Ingredient Logging ────────────────────────────────────────

  Future<Map<String, dynamic>> logIngredient({
    required DateTime date,
    required String ingredientId,
    required double quantity,
    required String unit,
    String mealType = 'BREAKFAST',
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/ingredients");
    final body = jsonEncode({
      'ingredient_id': ingredientId,
      'quantity':      quantity,
      'unit':          _normalizeUnit(unit),
      'type':          mealType,
    });
    debugPrint("logIngredient body: $body");
    try {
      final response = await ApiClient.post(uri, body: body);
      debugPrint("logIngredient ${response.statusCode}: ${response.body}");
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        _logByDateCache.remove(_fmt(date));
        return res['data'] as Map<String, dynamic>? ?? {};
      }
      final msg = (res['message'] as String?) ?? '';
      if (msg.toLowerCase().contains('100g') || msg.toLowerCase().contains('portion')) {
        throw Exception('This ingredient cannot be logged — nutrition data is incomplete.');
      }
      final errors = res['errors'];
      final detail = errors != null ? errors.toString() : response.body;
      throw Exception("${msg.isNotEmpty ? msg : 'HTTP ${response.statusCode}'} | $detail");
    } catch (e) {
      debugPrint("Error logging ingredient: $e");
      throw Exception(e.toString());
    }
  }

  Future<Map<String, dynamic>> updateLoggedIngredient({
    required DateTime date,
    required String logIngredientId,
    required double quantity,
    required String unit,
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/ingredients/$logIngredientId");
    try {
      final response = await ApiClient.put(uri, body: jsonEncode({
        'quantity': quantity,
        'unit':     _normalizeUnit(unit),
      }));
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        _logByDateCache.remove(_fmt(date));
        return res['data'] as Map<String, dynamic>? ?? {};
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error updating logged ingredient: $e");
      throw Exception(e.toString());
    }
  }

  Future<void> deleteLoggedIngredient({
    required DateTime date,
    required String logIngredientId,
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/ingredients/$logIngredientId");
    try {
      final response = await ApiClient.delete(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _logByDateCache.remove(_fmt(date));
    } catch (e) {
      debugPrint("Error deleting logged ingredient: $e");
      throw Exception(e.toString());
    }
  }

  // ── Log Retrieval ─────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMealLogs(DateTime date) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/meals");
    try {
      final response = await ApiClient.get(uri);
      if (!_isSuccess(response.statusCode)) return [];
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      final data = res['data'];
      if (data is List) return data.cast<Map<String, dynamic>>();
      if (data is Map) {
        final list = data['meals'] ?? data['meal_logs'] ?? data['mealLogs'] ?? data['data'];
        if (list is List) return list.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint("getMealLogs error: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>> getLogByDate(DateTime date) async {
    final key = _fmt(date);
    final cached = _logByDateCache[key];
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/logs/$key");
    try {
      final response = await ApiClient.get(uri);
      debugPrint('getLogByDate $key → ${response.statusCode}: ${response.body.substring(0, response.body.length.clamp(0, 400))}');
      if (!_isSuccess(response.statusCode)) return {};
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      final data = res['data'] as Map<String, dynamic>? ?? {};
      _logByDateCache[key] = data;
      return data;
    } catch (e) {
      debugPrint("Error fetching log for $key: $e");
      return {};
    }
  }

  Future<List<Map<String, dynamic>>> getLogs({
    required DateTime startDate,
    DateTime? endDate,
    int page = 1,
    int limit = 10,
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs").replace(queryParameters: {
      'start_date': _fmt(startDate),
      if (endDate != null) 'end_date': _fmt(endDate),
      'page':  page.toString(),
      'limit': limit.toString(),
    });
    try {
      final response = await ApiClient.get(uri);
      debugPrint('getLogs ${response.statusCode}: ${response.body.substring(0, response.body.length.clamp(0, 300))}');
      if (!_isSuccess(response.statusCode)) return [];
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      final data = res['data'];
      if (data is List) return data.cast<Map<String, dynamic>>();
      if (data is Map) {
        for (final key in ['logs', 'history', 'data', 'items']) {
          final v = data[key];
          if (v is List) return v.cast<Map<String, dynamic>>();
        }
      }
      return [];
    } catch (e) {
      debugPrint("Error fetching logs: $e");
      return [];
    }
  }

  // ── History ───────────────────────────────────────────────────

  Future<Map<String, dynamic>> getMealHistory({int page = 1, int limit = 10}) async {
    final uri = Uri.parse("$baseUrl/api/meals/history")
        .replace(queryParameters: {'page': page.toString(), 'limit': limit.toString()});
    try {
      final response = await ApiClient.get(uri);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("getMealHistory error: $e");
      throw Exception(e.toString());
    }
  }

  Future<Map<String, dynamic>> getIngredientHistory({int page = 1, int limit = 10}) async {
    final uri = Uri.parse("$baseUrl/api/ingredients/history")
        .replace(queryParameters: {'page': page.toString(), 'limit': limit.toString()});
    try {
      final response = await ApiClient.get(uri);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("getIngredientHistory error: $e");
      throw Exception(e.toString());
    }
  }
}
