import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/meal_plan_model.dart';

class MealPlanService {
  final String _base = ApiConstants.baseUrl;

  bool _ok(int code) => code >= 200 && code < 300;

  // ── Plans ─────────────────────────────────────────────────────────────────

  Future<MealPlan> createMealPlan({
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan');
    final response = await ApiClient.post(uri, body: jsonEncode({
      'description': description,
      'start_date': _fmt(startDate),
      'end_date': _fmt(endDate),
    }));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      return MealPlan.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<({List<MealPlan> plans, int total, int totalPages})> getMealPlans({
    int page = 1,
    int limit = 10,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan').replace(queryParameters: {
      'page': page.toString(),
      'limit': limit.toString(),
    });
    final response = await ApiClient.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      final outer = body['data'] as Map<String, dynamic>;
      final list = (outer['data'] as List<dynamic>)
          .map((j) => MealPlan.fromJson(j as Map<String, dynamic>))
          .toList();
      final meta = outer['meta'] as Map<String, dynamic>;
      return (
        plans: list,
        total: meta['total'] as int,
        totalPages: meta['total_pages'] as int,
      );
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
    String? description,
    DateTime? endDate,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plan/$id');
    final payload = <String, dynamic>{};
    if (description != null) payload['description'] = description;
    if (endDate != null) payload['end_date'] = _fmt(endDate);
    final response = await ApiClient.patch(uri, body: jsonEncode(payload));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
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
  }

  Future<MealPlanSuggestions> getSuggestions(String id) async {
    final uri = Uri.parse('$_base/api/meal-plan/$id/suggest');
    final response = await ApiClient.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      return parseSuggestions(body['data'] as Map<String, dynamic>);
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
    final uri = Uri.parse('$_base/api/meal-plans/$planId/meals');
    final response = await ApiClient.post(uri, body: jsonEncode({
      'meal_id': mealId,
      'planned_date': _fmt(plannedDate),
      'meal_type': mealType,
    }));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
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
    final uri = Uri.parse('$_base/api/meal-plans/$planId/meals/$entryId');
    final payload = <String, dynamic>{};
    if (plannedDate != null) payload['planned_date'] = _fmt(plannedDate);
    if (mealType != null) payload['meal_type'] = mealType;
    final response = await ApiClient.patch(uri, body: jsonEncode(payload));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (_ok(response.statusCode)) {
      return MealPlanEntry.fromJson(body['data'] as Map<String, dynamic>);
    }
    throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
  }

  Future<void> deleteMealEntry({
    required String planId,
    required String entryId,
  }) async {
    final uri = Uri.parse('$_base/api/meal-plans/$planId/meals/$entryId');
    final response = await ApiClient.delete(uri);
    if (!_ok(response.statusCode)) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'HTTP ${response.statusCode}');
    }
  }

  Future<List<MealPlanEntry>> getMealEntries(String planId) async {
    try {
      final uri = Uri.parse('$_base/api/meal-plans/$planId/meals');
      final response = await ApiClient.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (_ok(response.statusCode)) {
        final raw = body['data'];
        List<dynamic> list;
        if (raw is List) {
          list = raw;
        } else if (raw is Map && raw['data'] is List) {
          list = raw['data'] as List;
        } else {
          return [];
        }
        return list
            .map((j) => MealPlanEntry.fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
