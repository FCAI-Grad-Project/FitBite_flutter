import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class LogService {
  final String baseUrl = ApiConstants.baseUrl;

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
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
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
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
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
  }) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/ingredients");
    final body = jsonEncode({
      'ingredient_id': ingredientId,
      'quantity':      quantity,
      'unit':          _normalizeUnit(unit),
    });
    debugPrint("logIngredient body: $body");
    try {
      final response = await ApiClient.post(uri, body: body);
      debugPrint("logIngredient ${response.statusCode}: ${response.body}");
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
      final errors = res['errors'];
      final detail = errors != null ? errors.toString() : response.body;
      throw Exception("${res['message'] ?? 'HTTP ${response.statusCode}'} | $detail");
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
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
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
    } catch (e) {
      debugPrint("Error deleting logged ingredient: $e");
      throw Exception(e.toString());
    }
  }

  // ── Local Meal Log Cache (SharedPreferences) ─────────────────
  static const _kMealLogsPrefix = 'meal_logs_';

  Future<void> storeMealLogLocally({
    required DateTime date,
    required String logId,
    required String mealId,
    required String name,
    required double totalCalories,
    required String mealType,
    required double portionMultiplier,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key   = '$_kMealLogsPrefix${_fmt(date)}';
    final raw   = prefs.getString(key);
    final list  = raw != null
        ? (jsonDecode(raw) as List).cast<Map<String, dynamic>>()
        : <Map<String, dynamic>>[];
    list.removeWhere((e) => e['id'] == logId);
    list.add({
      'id': logId,
      'meal_type': mealType,
      'portion_multiplier': portionMultiplier,
      'meal': {'id': mealId, 'name': name, 'total_calories': totalCalories},
    });
    await prefs.setString(key, jsonEncode(list));
  }

  Future<List<Map<String, dynamic>>> getMealLogsLocally(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString('$_kMealLogsPrefix${_fmt(date)}');
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> removeMealLogLocally({
    required DateTime date,
    required String logId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key   = '$_kMealLogsPrefix${_fmt(date)}';
    final raw   = prefs.getString(key);
    if (raw == null) return;
    final list  = (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .where((e) => e['id'] != logId)
        .toList();
    await prefs.setString(key, jsonEncode(list));
  }

  // ── Log Retrieval ─────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMealLogs(DateTime date) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}/meals");
    try {
      final response = await ApiClient.get(uri);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        final data = res['data'];
        if (data is List) return data.cast<Map<String, dynamic>>();
        if (data is Map) {
          final list = data['meals'] ?? data['meal_logs'] ?? data['mealLogs'] ?? data['data'];
          if (list is List) return list.cast<Map<String, dynamic>>();
        }
        return [];
      }
      return [];
    } catch (e) {
      debugPrint("getMealLogs error: $e");
      return [];
    }
  }

  Future<Map<String, dynamic>> getLogByDate(DateTime date) async {
    final uri = Uri.parse("$baseUrl/api/logs/${_fmt(date)}");
    try {
      final response = await ApiClient.get(uri);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) return res['data'] as Map<String, dynamic>? ?? {};
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error fetching log for ${_fmt(date)}: $e");
      throw Exception(e.toString());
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
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        final data = res['data'];
        if (data is List) return data.cast<Map<String, dynamic>>();
        if (data is Map && data['logs'] != null) {
          return (data['logs'] as List).cast<Map<String, dynamic>>();
        }
        return [];
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error fetching logs: $e");
      throw Exception(e.toString());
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
