import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/meal_model.dart';

class MealService {
  final String baseUrl = ApiConstants.baseUrl;

  bool _isSuccess(int code) => code >= 200 && code < 300;

  Future<List<Meal>> getMeals({
    int page = 1,
    int limit = 10,
    String search = '',
    String type = '',
    String tag = '',
  }) async {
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
        return mealsList.map((j) => Meal.fromJson(j as Map<String, dynamic>)).toList();
      }
      throw Exception("HTTP ${response.statusCode}: ${response.body}");
    } catch (e) {
      debugPrint("Error fetching meals: $e");
      throw Exception(e.toString());
    }
  }

  Future<Meal> getMealById(String id) async {
    final uri = Uri.parse("$baseUrl/api/meals/$id");
    try {
      final response = await ApiClient.get(uri);
      if (_isSuccess(response.statusCode)) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        return Meal.fromJson(responseData['data'] as Map<String, dynamic>);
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
      if (_isSuccess(response.statusCode)) return Meal.fromJson(res['data'] as Map<String, dynamic>);
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error creating meal: $e");
      throw Exception(e.toString());
    }
  }

  Future<Meal> updateMeal(String id, Map<String, dynamic> data) async {
    final uri = Uri.parse("$baseUrl/api/meals/$id");
    try {
      final response = await ApiClient.put(uri, body: jsonEncode(data));
      final res = jsonDecode(response.body);
      if (_isSuccess(response.statusCode)) return Meal.fromJson(res['data'] as Map<String, dynamic>);
      throw Exception(res['message'] ?? "HTTP ${response.statusCode}");
    } catch (e) {
      debugPrint("Error updating meal $id: $e");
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
    } catch (e) {
      debugPrint("Error deleting meal $id: $e");
      throw Exception(e.toString());
    }
  }

  // Photo upload uses multipart — still needs manual auth header
  Future<void> uploadMealPhoto(String mealId, File photo) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ?? '';
    final uri = Uri.parse("$baseUrl/api/meals/$mealId/photo");
    try {
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath('file', photo.path));
      final streamed = await request.send();
      if (!_isSuccess(streamed.statusCode)) {
        throw Exception("Photo upload failed: HTTP ${streamed.statusCode}");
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
    } catch (e) {
      debugPrint("Error deleting photo for meal $mealId: $e");
      throw Exception(e.toString());
    }
  }
}
