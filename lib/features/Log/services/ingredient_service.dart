import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../models/food_item.dart';

class IngredientService {
  final String baseUrl = ApiConstants.baseUrl;

  // Ingredients are reference nutrition data the app never lets users edit,
  // so a plain app-lifetime cache is safe with no invalidation needed.
  static final Map<String, FoodItem> _byIdCache = {};

  Future<List<FoodItem>> getIngredients({
    int page = 1,
    int limit = 100,
    String search = '',
    String type = '',
  }) async {
    final queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
      'search': search,
      'type': type,
    };

    final uri = Uri.parse("$baseUrl/api/ingredients").replace(queryParameters: queryParams);

    try {
      final response = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        // API returns array directly
        if (decoded is List) {
          return decoded.map((json) => FoodItem.fromJson(json)).toList();
        }

        final Map<String, dynamic> responseData = decoded as Map<String, dynamic>;
        debugPrint("API response keys: ${responseData.keys}");

        final dynamic raw = responseData['data'] ?? responseData['ingredients'] ?? responseData['items'];

        if (raw == null) {
          throw Exception("No data field in response. Keys: ${responseData.keys}");
        }

        // data is a nested object like { "ingredients": [...] }
        if (raw is Map) {
          final List<dynamic>? nested =
              raw['ingredients'] ?? raw['items'] ?? raw['results'] ?? raw['data'];
          if (nested == null) {
            throw Exception("Unexpected data shape. Keys inside data: ${raw.keys}");
          }
          return nested.map((json) => FoodItem.fromJson(json)).toList();
        }

        // data is directly the array
        if (raw is List) {
          return raw.map((json) => FoodItem.fromJson(json)).toList();
        }

        throw Exception("Unexpected data type: ${raw.runtimeType}");
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching ingredients: $e");
      throw Exception(e.toString());
    }
  }

  Future<FoodItem> getIngredientById(String id) async {
    final cached = _byIdCache[id];
    if (cached != null) return cached;

    final uri = Uri.parse("$baseUrl/api/ingredients/$id");

    try {
      final response = await http.get(
        uri,
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final data = responseData['data'] as Map<String, dynamic>;
        final item = FoodItem.fromJson(data);
        _byIdCache[id] = item;
        return item;
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching ingredient $id: $e");
      throw Exception(e.toString());
    }
  }
}
