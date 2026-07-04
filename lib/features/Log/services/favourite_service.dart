import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/food_item.dart';
import '../models/meal_model.dart';

class FavouriteService {
  final String baseUrl = ApiConstants.baseUrl;

  // Favourite lists are re-fetched independently by every tab/screen that
  // shows them (the "Meals" tab and "Favourites" tab in logFood.dart both
  // called this on every mount). Cache the raw list per kind and invalidate
  // on the corresponding add/remove call — every derived getter below reads
  // through these two, so caching here covers all of them at once.
  static List<Map<String, dynamic>>? _mealFavCache;
  static List<Map<String, dynamic>>? _ingredientFavCache;

  static void clearCache() {
    _mealFavCache = null;
    _ingredientFavCache = null;
  }

  bool _isSuccess(int code) => code >= 200 && code < 300;

  // ── Meal Favourites ──────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getFavourites() async {
    final cached = _mealFavCache;
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/meals/favorites");
    try {
      final response = await ApiClient.get(uri);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        final data = res['data'];
        final list = data is List ? data.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
        _mealFavCache = list;
        return list;
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error fetching meal favourites: $e");
      throw Exception(e.toString());
    }
  }

  Future<Set<String>> getFavouriteMealIds() async {
    final list = await getFavourites();
    return list.map((e) => e['meal_id'].toString()).toSet();
  }

  Future<void> addFavourite(String mealId) async {
    final uri = Uri.parse("$baseUrl/api/meals/$mealId/favorites");
    try {
      final response = await ApiClient.post(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _mealFavCache = null;
    } catch (e) {
      debugPrint("Error adding meal favourite $mealId: $e");
      throw Exception(e.toString());
    }
  }

  Future<void> removeFavourite(String mealId) async {
    final uri = Uri.parse("$baseUrl/api/meals/$mealId/favorites");
    try {
      final response = await ApiClient.delete(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _mealFavCache = null;
    } catch (e) {
      debugPrint("Error removing meal favourite $mealId: $e");
      throw Exception(e.toString());
    }
  }

  Future<bool> toggleFavourite(String mealId, {required bool currentlyFavourited}) async {
    if (currentlyFavourited) {
      await removeFavourite(mealId);
      return false;
    } else {
      await addFavourite(mealId);
      return true;
    }
  }

  Future<List<Meal>> getFavouriteMeals() async {
    try {
      final list = await getFavourites();
      return list.map((e) {
        // Try nested meal object (full data)
        if (e['meal'] is Map<String, dynamic>) {
          return Meal.fromJson(e['meal'] as Map<String, dynamic>);
        }
        // Flat — meal_id is the real ID
        if (e.containsKey('meal_id')) {
          return Meal.fromJson({...e, 'id': e['meal_id']});
        }
        return Meal.fromJson(e);
      }).where((m) => m.id.isNotEmpty && m.name.isNotEmpty).toList();
    } catch (e) {
      debugPrint("Error fetching favourite meals: $e");
      return [];
    }
  }

  // ── Ingredient Favourites ────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _getIngredientFavouritesRaw() async {
    final cached = _ingredientFavCache;
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/ingredients/favorites");
    final response = await ApiClient.get(uri);
    final res = jsonDecode(response.body) as Map<String, dynamic>;
    if (_isSuccess(response.statusCode)) {
      final data = res['data'];
      final list = data is List ? data.cast<Map<String, dynamic>>() : <Map<String, dynamic>>[];
      _ingredientFavCache = list;
      return list;
    }
    throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
  }

  Future<Set<String>> getIngredientFavouriteIds() async {
    try {
      final list = await _getIngredientFavouritesRaw();
      return list.map((e) {
        // Same pattern as meal favourites — look for ingredient_id first
        if (e.containsKey('ingredient_id')) return e['ingredient_id'].toString();
        if (e['ingredient'] is Map) return ((e['ingredient'] as Map)['id'] ?? '').toString();
        return (e['id'] ?? '').toString();
      }).where((id) => id.isNotEmpty).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<List<FoodItem>> getIngredientFavourites() async {
    try {
      final list = await _getIngredientFavouritesRaw();
      return list.map((e) {
        // Try nested ingredient object (full data)
        if (e['ingredient'] is Map<String, dynamic>) {
          return FoodItem.fromJson(e['ingredient'] as Map<String, dynamic>);
        }
        // Flat object — ingredient_id is the real ID
        if (e.containsKey('ingredient_id')) {
          return FoodItem.fromJson({...e, 'id': e['ingredient_id']});
        }
        return FoodItem.fromJson(e);
      }).where((f) => f.id.isNotEmpty && f.name.isNotEmpty).toList();
    } catch (e) {
      debugPrint("Error fetching ingredient favourites: $e");
      return [];
    }
  }

  Future<void> addIngredientFavourite(String ingredientId) async {
    final uri = Uri.parse("$baseUrl/api/ingredients/$ingredientId/favorites");
    try {
      final response = await ApiClient.post(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _ingredientFavCache = null;
    } catch (e) {
      debugPrint("Error adding ingredient favourite $ingredientId: $e");
      throw Exception(e.toString());
    }
  }

  Future<void> removeIngredientFavourite(String ingredientId) async {
    final uri = Uri.parse("$baseUrl/api/ingredients/$ingredientId/favorites");
    try {
      final response = await ApiClient.delete(uri);
      if (!_isSuccess(response.statusCode)) {
        final res = jsonDecode(response.body) as Map<String, dynamic>;
        throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
      }
      _ingredientFavCache = null;
    } catch (e) {
      debugPrint("Error removing ingredient favourite $ingredientId: $e");
      throw Exception(e.toString());
    }
  }

  Future<bool> toggleIngredientFavourite(String ingredientId, {required bool currentlyFavourited}) async {
    if (currentlyFavourited) {
      await removeIngredientFavourite(ingredientId);
      return false;
    } else {
      await addIngredientFavourite(ingredientId);
      return true;
    }
  }
}
