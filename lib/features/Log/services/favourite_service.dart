import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

class FavouriteService {
  final String baseUrl = ApiConstants.baseUrl;

  bool _isSuccess(int code) => code >= 200 && code < 300;

  Future<List<Map<String, dynamic>>> getFavourites() async {
    final uri = Uri.parse("$baseUrl/api/meals/favorites");
    try {
      final response = await ApiClient.get(uri);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        final data = res['data'];
        if (data is List) return data.cast<Map<String, dynamic>>();
        return [];
      }
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error fetching favourites: $e");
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
    } catch (e) {
      debugPrint("Error adding favourite $mealId: $e");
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
    } catch (e) {
      debugPrint("Error removing favourite $mealId: $e");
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
}
