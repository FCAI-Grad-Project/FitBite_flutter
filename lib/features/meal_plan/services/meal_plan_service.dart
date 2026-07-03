import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/meal_plan_model.dart';

class MealPlanService {
  final String _base = ApiConstants.baseUrl;

  // `getMealPlans` is called independently by the meal-plan landing screen,
  // the main meal-plan screen, and its "previous plans" sheet — each with
  // its own (page, limit). Cache per (page, limit) key and drop the whole
  // cache on any write, since plan create/update/delete/autofill can all
  // change what that list should return.
  static final Map<String, ({List<MealPlan> plans, int total, int totalPages})> _plansCache = {};

  // getSuggestions(planId) is called from both the main meal-plan screen
  // (on load, after create, after autofill) and the landing screen — cached
  // per plan, invalidated whenever that plan's entries change.
  static final Map<String, MealPlanSuggestions> _suggestionsCache = {};

  static void clearCache() {
    _plansCache.clear();
    _suggestionsCache.clear();
  }

  bool _ok(int code) => code >= 200 && code < 300;

  // ── Plans ─────────────────────────────────────────────────────────────────

  Future<MealPlan> createMealPlan({
    String name = 'New Plan',
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan');
    final response = await ApiClient.post(uri, body: jsonEncode({
      'name': name,
      'description': description,
      'start_date': _fmt(startDate),
      'end_date': _fmt(endDate),
    }));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      _plansCache.clear();
      return MealPlan.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<({List<MealPlan> plans, int total, int totalPages})> getMealPlans({
    int page = 1,
    int limit = 10,
  }) async {
    final cacheKey = '$page:$limit';
    final cached = _plansCache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse('$_base/api/meal-plan').replace(queryParameters: {
      'page': page.toString(),
      'limit': limit.toString(),
    });
    final response = await ApiClient.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      final data = body['data'];
      List<dynamic> rawList = [];
      int total = 0;
      int totalPages = 1;

      if (data is List) {
        rawList = data;
        total = data.length;
      } else if (data is Map<String, dynamic>) {
        final inner = data['data'];
        if (inner is List) {
          rawList = inner;
        }
        final meta = data['meta'];
        if (meta is Map<String, dynamic>) {
          total = (meta['total'] as num?)?.toInt() ?? rawList.length;
          totalPages = (meta['total_pages'] as num?)?.toInt() ?? 1;
        }
      }

      final result = (
        plans: rawList
            .map((j) => MealPlan.fromJson(j as Map<String, dynamic>))
            .toList(),
        total: total,
        totalPages: totalPages,
      );
      _plansCache[cacheKey] = result;
      return result;
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<MealPlan> getMealPlanById(String id) async {
    final uri = Uri.parse('$_base/api/meal-plan/$id');
    final response = await ApiClient.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      return MealPlan.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<MealPlan> updateMealPlan(
    String id, {
    String? name,
    String? description,
    DateTime? endDate,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan/$id');
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name;
    if (description != null) payload['description'] = description;
    if (endDate != null) payload['end_date'] = _fmt(endDate);
    final response = await ApiClient.patch(uri, body: jsonEncode(payload));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      _plansCache.clear();
      return MealPlan.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<void> deleteMealPlan(String id) async {
    final uri = Uri.parse('$_base/api/meal-plan/$id');
    final response = await ApiClient.delete(uri);
    if (!_ok(response.statusCode)) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
    }
    _plansCache.clear();
  }

  Future<MealPlan> autofillPlan(String planId) async {
    final uri = Uri.parse('$_base/api/meal-plan/$planId/autofill');
    final response = await ApiClient.post(uri, body: '{}');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      _plansCache.clear();
      _suggestionsCache.remove(planId);
      return MealPlan.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<MealPlanSuggestions> getSuggestions(String id) async {
    final cached = _suggestionsCache[id];
    if (cached != null) return cached;

    final uri = Uri.parse('$_base/api/meal-plan/$id/suggest');
    final response = await ApiClient.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      final raw = body['data'];
      MealPlanSuggestions suggestions;
      if (raw is Map<String, dynamic>) {
        suggestions = parseSuggestions(raw);
      } else if (raw is Map) {
        suggestions = parseSuggestions(raw.map((k, v) => MapEntry(k.toString(), v)));
      } else {
        suggestions = {};
      }
      _suggestionsCache[id] = suggestions;
      return suggestions;
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  // ── Plan meal entries ─────────────────────────────────────────────────────

  Future<MealPlanEntry> addMealEntry({
    required String planId,
    required String mealId,
    required DateTime plannedDate,
    required String mealType,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan/$planId/meals');
    debugPrint('[addMealEntry] POST $uri | planId=$planId mealId=$mealId');
    final response = await ApiClient.post(uri, body: jsonEncode({
      'meal_id': mealId,
      'planned_date': _fmt(plannedDate),
      'meal_type': mealType,
    }));
    debugPrint('[addMealEntry] ${response.statusCode}: ${response.body.substring(0, response.body.length.clamp(0, 300))}');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      _suggestionsCache.remove(planId);
      return MealPlanEntry.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<MealPlanEntry> updateMealEntry({
    required String planId,
    required String entryId,
    DateTime? plannedDate,
    String? mealType,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan/$planId/meals/$entryId');
    final payload = <String, dynamic>{};
    if (plannedDate != null) payload['planned_date'] = _fmt(plannedDate);
    if (mealType != null) payload['meal_type'] = mealType;
    final response = await ApiClient.patch(uri, body: jsonEncode(payload));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      _suggestionsCache.remove(planId);
      return MealPlanEntry.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<void> deleteMealEntry({
    required String planId,
    required String entryId,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan/$planId/meals/$entryId');
    final response = await ApiClient.delete(uri);
    if (!_ok(response.statusCode)) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
    }
    _suggestionsCache.remove(planId);
  }

  Future<List<MealPlanEntry>> getMealEntries(String planId) async {
    try {
      final uri = Uri.parse('$_base/api/meal-plan/$planId');
      final response = await ApiClient.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (_ok(response.statusCode)) {
        final data = body['data'];
        List<dynamic>? list;
        if (data is Map) {
          final raw = data['meals'];
          if (raw is List) list = raw;
        }
        if (list == null) return [];
        final result = <MealPlanEntry>[];
        for (final j in list) {
          if (j is Map) {
            try {
              result.add(MealPlanEntry.fromJson(
                  j.map((k, v) => MapEntry(k.toString(), v))));
            } catch (_) {}
          }
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
