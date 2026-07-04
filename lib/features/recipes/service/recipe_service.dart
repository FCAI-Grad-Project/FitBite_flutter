import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/recipe_model.dart';

class MealsApiService {
  final String baseUrl;

  MealsApiService({this.baseUrl = ApiConstants.baseUrl});

  // Recipes are curated/global content — this service has no write methods
  // at all, so once fetched they're safe to cache for the rest of the app
  // session with no invalidation. This also means MealsCubit's own
  // per-instance _typeCache resetting on every screen re-visit is harmless:
  // the underlying service call below now answers from cache instead of
  // the network regardless.
  static final Map<String, MealsResponse> _pagedCache = {};
  static SimpleRecipesResponse? _featuredCache;
  static SimpleRecipesResponse? _recommendedCache;

  static void clearCache() {
    _pagedCache.clear();
    _featuredCache = null;
    _recommendedCache = null;
  }

  Future<MealsResponse> _getPagedMeals(Map<String, String> queryParams) async {
    final cacheKey = (queryParams.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    final cached = _pagedCache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse('$baseUrl/api/meals').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final response = await ApiClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to load meals (status ${response.statusCode})');
    }
    final result = MealsResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
    _pagedCache[cacheKey] = result;
    return result;
  }

  Future<SimpleRecipesResponse> getFeaturedMeals() async {
    final cached = _featuredCache;
    if (cached != null) return cached;

    final uri = Uri.parse('$baseUrl/api/recipes/featured');
    final response = await ApiClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load featured meals (status ${response.statusCode})');
    }
    final result = SimpleRecipesResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
    _featuredCache = result;
    return result;
  }

  Future<SimpleRecipesResponse> getRecommendedMeals() async {
    final cached = _recommendedCache;
    if (cached != null) return cached;

    final uri = Uri.parse('$baseUrl/api/recipes/recommended');
    final response = await ApiClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load recommended meals (status ${response.statusCode})');
    }
    final result = SimpleRecipesResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
    _recommendedCache = result;
    return result;
  }

  Future<MealsResponse> getMealsByType({
    String? type,
    int page = 1,
    int limit = 10,
  }) async {
    final params = <String, String>{'page': '$page', 'limit': '$limit'};
    if (type != null) params['type'] = type;
    return _getPagedMeals(params);
  }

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

    return _getPagedMeals(params);
  }
}
