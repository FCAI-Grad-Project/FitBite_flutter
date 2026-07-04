import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/food_item.dart';

class IngredientService {
  final String baseUrl = ApiConstants.baseUrl;

  // Ingredients are reference nutrition data the app never lets users edit,
  // so a plain app-lifetime cache is safe with no invalidation needed.
  static final Map<String, FoodItem> _byIdCache = {};

  // The browse/search list is re-fetched independently every time a search
  // tab mounts, most commonly with the same default (empty search) query.
  // Cache per query key; safe forever for the same reason as _byIdCache.
  static final Map<String, List<FoodItem>> _listCache = {};

  static void clearCache() {
    _byIdCache.clear();
    _listCache.clear();
  }

  Future<List<FoodItem>> getIngredients({
    int page = 1,
    int limit = 100,
    String search = '',
    String type = '',
  }) async {
    final cacheKey = '$page:$limit:$search:$type';
    final cached = _listCache[cacheKey];
    if (cached != null) return cached;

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

        List<FoodItem> parse(List<dynamic> raw) =>
            raw.map((json) => FoodItem.fromJson(json)).toList();

        List<FoodItem> items;
        // API returns array directly
        if (decoded is List) {
          items = parse(decoded);
        } else {
          final Map<String, dynamic> responseData = decoded as Map<String, dynamic>;
          debugPrint("API response keys: ${responseData.keys}");

          final dynamic raw = responseData['data'] ?? responseData['ingredients'] ?? responseData['items'];

          if (raw == null) {
            throw Exception("No data field in response. Keys: ${responseData.keys}");
          }

          if (raw is Map) {
            // data is a nested object like { "ingredients": [...] }
            final List<dynamic>? nested =
                raw['ingredients'] ?? raw['items'] ?? raw['results'] ?? raw['data'];
            if (nested == null) {
              throw Exception("Unexpected data shape. Keys inside data: ${raw.keys}");
            }
            items = parse(nested);
          } else if (raw is List) {
            // data is directly the array
            items = parse(raw);
          } else {
            throw Exception("Unexpected data type: ${raw.runtimeType}");
          }
        }

        // Not seeding _byIdCache from these results: list responses may omit
        // fields (e.g. portions) that the single-item endpoint includes, and
        // getIngredientById feeds the unit/portion picker — poisoning it with
        // a lighter object here would silently break that elsewhere.
        _listCache[cacheKey] = items;
        return items;
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching ingredients: $e");
      throw Exception(e.toString());
    }
  }

  Future<List<FoodItem>> getRecentIngredients({int limit = 20}) async {
    final uri = Uri.parse("$baseUrl/api/ingredients/recent")
        .replace(queryParameters: {'limit': limit.toString()});

    try {
      // GET /api/ingredients/recent requires auth (unlike the other two
      // endpoints in this class, which are intentionally public) — the
      // raw http.get above never attached a token at all, so this always
      // 401'd with "No token provided". ApiClient attaches it correctly
      // and gets the 401-refresh-retry behavior for free.
      final response = await ApiClient.get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        List<FoodItem> parse(List<dynamic> raw) =>
            raw.map((json) => FoodItem.fromJson(json)).toList();

        if (decoded is List) return parse(decoded);

        final Map<String, dynamic> responseData = decoded as Map<String, dynamic>;
        final dynamic raw = responseData['data'] ?? responseData['ingredients'] ?? responseData['items'];
        if (raw == null) {
          throw Exception("No data field in response. Keys: ${responseData.keys}");
        }
        if (raw is List) return parse(raw);
        if (raw is Map) {
          final List<dynamic>? nested =
              raw['ingredients'] ?? raw['items'] ?? raw['results'] ?? raw['data'];
          if (nested == null) {
            throw Exception("Unexpected data shape. Keys inside data: ${raw.keys}");
          }
          return parse(nested);
        }
        throw Exception("Unexpected data type: ${raw.runtimeType}");
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching recent ingredients: $e");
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
