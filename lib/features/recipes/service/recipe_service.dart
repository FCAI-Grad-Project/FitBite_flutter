// ─── meals_api_service.dart ────────────────────────────────────────────────
// Talks to GET /api/meals.
//
// Two distinct query paths now:
//   1) getMealsByType(...)   -> used by the bottom "Breakfast/Lunch/.." arrow
//      section. Filters server-side with `type=`, one page at a time.
//   2) searchMeals(...)      -> used by the search/filter panel. Combines
//      search / ingredients / tag / min_coverage in a single request, with
//      page/limit for explicit pagination (no auto-loading).
//
// Empty/null filters are simply omitted from the query string - never sent
// as empty params (matches the curl example: `&ingredients&min_coverage&...`
// with nothing after `=` means "not really set").

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/recipe_model.dart';

class MealsApiService {
  final String baseUrl;
  final String? authToken;

  MealsApiService({
    this.baseUrl = 'http://localhost:3000',
    this.authToken,
  });

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (authToken != null) 'authorization': 'Bearer $authToken',
  };

  Future<MealsResponse> _get(Map<String, String> queryParams) async {
    final uri = Uri.parse('$baseUrl/api/meals').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final response = await http.get(uri, headers: _headers);

    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load meals (status ${response.statusCode})');
    }
    return MealsResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Plain page fetch, no filters. Kept for any existing caller that just
  /// wants "everything".
  Future<MealsResponse> getMealsPage({int page = 1, int limit = 50}) async {
    return _get({'page': '$page', 'limit': '$limit'});
  }

  /// Fetches every page and returns the full flat list of meals.
  /// Kept for compatibility with any existing caller; the bottom
  /// "Breakfast/Lunch/.." section no longer uses this (see
  /// [getMealsByType]) since that filter is now server-side.
  Future<List<Meal>> getAllMeals({int pageSize = 100}) async {
    final List<Meal> all = [];
    int page = 1;
    bool hasNext = true;
    while (hasNext) {
      final res = await getMealsPage(page: page, limit: pageSize);
      all.addAll(res.data.meals);
      hasNext = res.data.meta.hasNext;
      page++;
    }
    return all;
  }

  /// "Recommended for you" section. One page at a time (no `type` filter,
  /// no client-side aggregation) - same pattern as [getMealsByType].
  Future<MealsResponse> getRecommendedMeals({
    int page = 1,
    int limit = 20,
  }) async {
    return _get({'page': '$page', 'limit': '$limit'});
  }

  /// Bottom section ("Breakfast/Lunch/Dinner/Snack" + arrow).
  /// Server-side `type=` filter, one page at a time - separate from search.
  Future<MealsResponse> getMealsByType({
    required String type, // 'BREAKFAST' | 'LUNCH' | 'DINNER' | 'SNACK'
    int page = 1,
    int limit = 10,
  }) async {
    return _get({
      'page': '$page',
      'limit': '$limit',
      'type': type,
    });
  }

  /// Search/filter panel. All filters are optional and combine with AND
  /// logic server-side (per the API): name, ingredients, tag, min_coverage
  /// can all be sent together in one request.
  Future<MealsResponse> searchMeals({
    int page = 1,
    int limit = 10,
    String? search,
    List<String>? ingredients,
    List<String>? tags,
    double? minCoverage,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };

    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (ingredients != null && ingredients.isNotEmpty) {
      params['ingredients'] = ingredients.join(',');
    }
    if (tags != null && tags.isNotEmpty) {
      params['tag'] = tags.join(',');
    }
    if (minCoverage != null) {
      params['min_coverage'] = minCoverage.toString();
    }

    return _get(params);
  }
}
