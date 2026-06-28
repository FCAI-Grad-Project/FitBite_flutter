import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/recipe_model.dart';

class MealsApiService {
  final String baseUrl;

  MealsApiService({this.baseUrl = ApiConstants.baseUrl});

  Future<MealsResponse> _getPagedMeals(Map<String, String> queryParams) async {
    final uri = Uri.parse('$baseUrl/api/meals').replace(
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final response = await ApiClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Failed to load meals (status ${response.statusCode})');
    }
    return MealsResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<SimpleRecipesResponse> getFeaturedMeals() async {
    final uri = Uri.parse('$baseUrl/api/recipes/featured');
    final response = await ApiClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load featured meals (status ${response.statusCode})');
    }
    return SimpleRecipesResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<SimpleRecipesResponse> getRecommendedMeals() async {
    final uri = Uri.parse('$baseUrl/api/recipes/recommended');
    final response = await ApiClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
          'Failed to load recommended meals (status ${response.statusCode})');
    }
    return SimpleRecipesResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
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
