import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';
import '../models/meal_model.dart';

class MealService {
  final String baseUrl = ApiConstants.baseUrl;

  Future<List<Meal>> getMeals({
    int page = 1,
    int limit = 10,
    String search = '',
    String type = '',
    String tag = '',
  }) async {
    final queryParams = {
      'page': page.toString(),
      'limit': limit.toString(),
      'search': search,
      'type': type,
      'tag': tag,
    };

    final uri = Uri.parse("$baseUrl/api/meals").replace(queryParameters: queryParams);

    try {
      final response = await http.get(
        uri,
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final data = responseData['data'];

        List<dynamic> mealsList;
        if (data is List) {
          mealsList = data;
        } else if (data is Map && data['meals'] != null) {
          mealsList = data['meals'] as List<dynamic>;
        } else {
          throw Exception("Unexpected meals response format");
        }

        return mealsList.map((json) => Meal.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching meals: $e");
      throw Exception(e.toString());
    }
  }

  Future<Meal> getMealById(String id) async {
    final uri = Uri.parse("$baseUrl/api/meals/$id");

    try {
      final response = await http.get(
        uri,
        headers: {"Content-Type": "application/json"},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final data = responseData['data'] as Map<String, dynamic>;
        return Meal.fromJson(data);
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error fetching meal $id: $e");
      throw Exception(e.toString());
    }
  }
}
