import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../../recipes/service/recipe_service.dart' show MealsApiService;
import '../models/meal_model.dart';

class MealService {
  final String baseUrl = ApiConstants.baseUrl;

  // Unlike ingredients, meals can be edited/deleted by their owner, so
  // cached entries are invalidated on every write below instead of being
  // kept forever.
  static final Map<String, Meal> _byIdCache = {};

  // getMeals/getMyMeals browse lists are fetched independently by logFood's
  // Meals tab, Meals_screen.dart, and CreateCustomMeal's discovery flow —
  // each hitting the same default (empty search) query on mount. Cache per
  // full query key; cleared on any create/update/delete/photo change since
  // any of those can change what these lists return.
  static final Map<String, List<Meal>> _listCache = {};

  static void clearCache() {
    _byIdCache.clear();
    _listCache.clear();
  }

  // MealsApiService (recipes module) reads this exact same /api/meals
  // resource for the Recipes browsing screens under its own static cache,
  // assumed there to be "curated/global content" that never changes. It
  // does change — through the writes below — so every write here has to
  // drop that cache too, or a created/edited/deleted meal (or its photo)
  // stays invisible/stale on the Recipes screens until logout.
  static void _clearRecipesBrowseCache() => MealsApiService.clearCache();

  bool _isSuccess(int code) => code >= 200 && code < 300;

  Future<List<Meal>> getMeals({
    int page = 1,
    int limit = 10,
    String search = '',
    String type = '',
    String tag = '',
  }) async {
    final cacheKey = 'meals:$page:$limit:$search:$type:$tag';
    final cached = _listCache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/meals").replace(queryParameters: {
      'page': page.toString(),
      'limit': limit.toString(),
      if (search.isNotEmpty) 'search': search,
      if (type.isNotEmpty) 'type': type,
      if (tag.isNotEmpty) 'tag': tag,
    });
    try {
      final response = await ApiClient.get(uri);
      debugPrint("getMeals status: ${response.statusCode}");
      if (_isSuccess(response.statusCode)) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final data = responseData['data'];
        List<dynamic> mealsList;
        if (data is List) {
          mealsList = data;
        } else if (data is Map && data['meals'] != null) {
          mealsList = data['meals'] as List<dynamic>;
        } else if (data is Map && data['data'] != null) {
          mealsList = data['data'] as List<dynamic>;
        } else {
          return [];
        }
        final meals = mealsList.map((j) => Meal.fromJson(j as Map<String, dynamic>)).toList();
        _listCache[cacheKey] = meals;
        return meals;
      }
      throw Exception("HTTP ${response.statusCode}: ${response.body}");
    } catch (e) {
      debugPrint("Error fetching meals: $e");
      throw Exception(e.toString());
    }
  }

  Future<Meal> getMealById(String id) async {
    final cached = _byIdCache[id];
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/meals/$id");
    try {
      final response = await ApiClient.get(uri);
      if (_isSuccess(response.statusCode)) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final meal = Meal.fromJson(responseData['data'] as Map<String, dynamic>);
        _byIdCache[id] = meal;
        return meal;
      }
      throw Exception("HTTP ${response.statusCode}: ${response.body}");
    } catch (e) {
      debugPrint("Error fetching meal $id: $e");
      throw Exception(e.toString());
    }
  }

  Future<Meal> createMeal(Map<String, dynamic> data) async {
    final uri = Uri.parse("$baseUrl/api/meals");
    try {
      final response = await ApiClient.post(uri, body: jsonEncode(data));
      final res = jsonDecode(response.body);
      if (_isSuccess(response.statusCode)) {
        final meal = Meal.fromJson(res['data'] as Map<String, dynamic>);
        _byIdCache[meal.id] = meal;
        _listCache.clear();
        _clearRecipesBrowseCache();
        return meal;
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error creating meal: $e");
      throw Exception(e.toString());
    }
  }

  Future<Meal> updateMeal(String id, Map<String, dynamic> data) async {
    final uri = Uri.parse("$baseUrl/api/meals/$id");
    try {
      // Try PUT first, fall back to PATCH if the server prefers it
      var response = await ApiClient.put(uri, body: jsonEncode(data));
      if (response.statusCode == 405) {
        response = await ApiClient.patch(uri, body: jsonEncode(data));
      }
      debugPrint("updateMeal status: ${response.statusCode}");
      debugPrint("updateMeal body: ${response.body}");
      final res = jsonDecode(response.body);
      if (_isSuccess(response.statusCode)) {
        _byIdCache.remove(id);
        _listCache.clear();
        _clearRecipesBrowseCache();
        final raw = res['data'];
        if (raw is Map<String, dynamic>) {
          final meal = Meal.fromJson(raw);
          _byIdCache[id] = meal;
          return meal;
        }
        // data field missing or null — fetch fresh copy
        return getMealById(id);
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error updating meal $id: $e");
      throw Exception(e.toString());
    }
  }

  Future<List<Meal>> getMyMeals({
    int page = 1,
    int limit = 20,
    String search = '',
  }) async {
    final cacheKey = 'mine:$page:$limit:$search';
    final cached = _listCache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/meals/mine").replace(queryParameters: {
      'page': page.toString(),
      'limit': limit.toString(),
      if (search.isNotEmpty) 'search': search,
    });
    try {
      final response = await ApiClient.get(uri);
      debugPrint("getMyMeals status: ${response.statusCode}");
      if (_isSuccess(response.statusCode)) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final data = responseData['data'];
        List<dynamic> mealsList;
        if (data is List) {
          mealsList = data;
        } else if (data is Map && data['meals'] != null) {
          mealsList = data['meals'] as List<dynamic>;
        } else if (data is Map && data['data'] != null) {
          mealsList = data['data'] as List<dynamic>;
        } else {
          return [];
        }
        final meals = mealsList.map((j) => Meal.fromJson(j as Map<String, dynamic>)).toList();
        _listCache[cacheKey] = meals;
        return meals;
      }
      throw Exception("HTTP ${response.statusCode}: ${response.body}");
    } catch (e) {
      debugPrint("Error fetching my meals: $e");
      throw Exception(e.toString());
    }
  }

  Future<void> deleteMeal(String id) async {
    final uri = Uri.parse("$baseUrl/api/meals/$id");
    try {
      final response = await ApiClient.delete(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body);
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _byIdCache.remove(id);
      _listCache.clear();
      _clearRecipesBrowseCache();
    } catch (e) {
      debugPrint("Error deleting meal $id: $e");
      throw Exception(e.toString());
    }
  }

  // Photo upload uses multipart — still needs manual auth header
  Future<String?> uploadMealPhoto(String mealId, File photo) async {
    final token = await ApiClient.getAccessToken();
    final uri = Uri.parse("$baseUrl/api/meals/$mealId/photo");
    try {
      final ext = photo.path.split('.').last.toLowerCase();
      final mime = ext == 'png' ? 'png' : ext == 'webp' ? 'webp' : 'jpeg';
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath(
          'file',
          photo.path,
          contentType: MediaType('image', mime),
        ));
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      debugPrint("Photo upload status: ${streamed.statusCode}");
      debugPrint("Photo upload body: $body");
      if (!_isSuccess(streamed.statusCode)) {
        String msg = "Photo upload failed: HTTP ${streamed.statusCode}";
        try {
          final decoded = jsonDecode(body);
          msg = decoded['message'] ?? decoded['error'] ?? msg;
        } catch (_) {
          if (body.isNotEmpty) msg = body;
        }
        throw Exception(msg);
      }
      _byIdCache.remove(mealId);
      _listCache.clear();
      _clearRecipesBrowseCache();
      try {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>?;
        return data?['photo_url'] as String? ?? data?['image_url'] as String?;
      } catch (_) {
        return null;
      }
    } catch (e) {
      debugPrint("Error uploading photo for meal $mealId: $e");
      throw Exception(e.toString());
    }
  }

  Future<void> deleteMealPhoto(String mealId) async {
    final uri = Uri.parse("$baseUrl/api/meals/$mealId/photo");
    try {
      final response = await ApiClient.delete(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body);
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _byIdCache.remove(mealId);
      _listCache.clear();
      _clearRecipesBrowseCache();
    } catch (e) {
      debugPrint("Error deleting photo for meal $mealId: $e");
      throw Exception(e.toString());
    }
  }
}
