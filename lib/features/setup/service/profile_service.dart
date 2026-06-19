// lib/features/setup/service/services.dart

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../models/profile_models.dart';

// ============= PROFILE SERVICE =============
class ProfileService {
  final String baseUrl = ApiConstants.baseUrl;

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  Future<ProfileSetupResult> setupProfile(ProfileSetupDto dto) async {
    final token = await _getToken();
    if (token.isEmpty) {
      throw Exception('User not authenticated');
    }

    final requestBody = jsonEncode(dto.toJson());

    print('========== 📤 PROFILE SETUP REQUEST ==========');
    print('URL: $baseUrl/api/users/user/profile/setup');
    print('Request Body: $requestBody');
    print('==============================================');

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/user/profile/setup'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: requestBody,
    );

    print('========== 📥 PROFILE SETUP RESPONSE ==========');
    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');
    print('===============================================');

    final body = _handleResponse(response);
    return ProfileSetupResult.fromJson(body);
  }

  Future<UserProfileData> getMe() async {
    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');
    final response = await http.get(
      Uri.parse('$baseUrl/api/users/me'),
      headers: {'Authorization': 'Bearer $token'},
    );
    final body = _handleResponse(response);
    return UserProfileData.fromJson(body as Map<String, dynamic>);
  }

  /// Returns true if the user has a profile, false if not, null if the token is invalid.
  /// Throws on network errors — let the caller decide the fallback.
  Future<bool?> checkProfileExists(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/users/me'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final profile = body['data']?['profile'];
        return profile != null;
      } else if (response.statusCode == 401) {
        return null; // token expired or invalid
      }
      return false;
    } catch (_) {
      rethrow;
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? error['error'] ?? 'Failed to setup profile');
    }
  }
}

// ============= AVATAR SERVICE =============
class AvatarService {
  final String baseUrl = ApiConstants.baseUrl;

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  Future<String> uploadAvatar(File imageFile) async {
    final token = await _getToken();
    if (token.isEmpty) {
      throw Exception('User not authenticated');
    }

    print('========== 📤 AVATAR UPLOAD REQUEST ==========');
    print('URL: $baseUrl/api/users/me/avatar');
    print('File: ${imageFile.path}');
    print('==============================================');

    final request = http.MultipartRequest(
      'PUT',
      Uri.parse('$baseUrl/api/users/me/avatar'),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print('========== 📥 AVATAR UPLOAD RESPONSE ==========');
    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');
    print('===============================================');

    final body = _handleResponse(response);
    final data = body['data'] as Map<String, dynamic>;
    return data['image_url'] as String;
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to upload avatar');
    }
  }
}

// ============= ALLERGY SERVICE =============
class AllergyService {
  final String baseUrl = ApiConstants.baseUrl;

  // ✅ IDs الصح من الـ DB
  static const List<Map<String, String>> commonAllergies = [
    {'id': 'cmq8jn4b5000d44s36hh9921y', 'name': 'Gluten', 'description': 'Wheat, barley, rye, and related grains'},
    {'id': 'cmq8jn4b4000c44s3j5wh5677', 'name': 'Dairy', 'description': 'Milk and dairy products'},
    {'id': 'cmq8jn4b4000b44s3j5gd21b8', 'name': 'Eggs', 'description': 'Hen eggs and egg-derived products'},
    {'id': 'cmq8jn4b6000e44s3augc2vuc', 'name': 'Nuts', 'description': 'Tree nuts including almonds, walnuts, cashews'},
    {'id': 'cmq8jn4b7000f44s3hh5djzw9', 'name': 'Peanuts', 'description': 'Peanuts and peanut products'},
    {'id': 'cmq8jn4b7000g44s3bqquab6hb', 'name': 'Shellfish', 'description': 'Shrimp, crab, lobster, and mollusks'},
    {'id': 'cmq8jn4b8000h44s3q8swumc7', 'name': 'Fish', 'description': 'Finned fish such as salmon, tuna, cod'},
    {'id': 'cmq8jn4bi000i44s3cna13abt', 'name': 'Soy', 'description': 'Soybeans and soy-derived products'},
  ];
  static String? getAllergyIdByName(String name) {
    final allergy = commonAllergies.firstWhere(
          (a) => a['name']?.toLowerCase() == name.toLowerCase(),
      orElse: () => {},
    );
    return allergy['id'];
  }

  static String getAllergyNameById(String id) {
    final allergy = commonAllergies.firstWhere(
          (a) => a['id'] == id,
      orElse: () => {'name': id},
    );
    return allergy['name']!;
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  Future<void> addAllergy(String allergyId, String severity) async {
    final token = await _getToken();
    if (token.isEmpty) {
      throw Exception('User not authenticated');
    }

    final severityUpper = severity.toUpperCase();

    final requestBody = jsonEncode({
      'allergy_id': allergyId,
      'severity': severityUpper,
    });

    print('========== 🔍 ALLERGY DEBUG ==========');
    print('1. allergyId المستلم: $allergyId');
    print('2. severity الأصلي: $severity');
    print('3. severity بعد التحويل: $severityUpper');
    print('4. Request Body كامل: $requestBody');
    print('======================================');

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/me/allergies'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: requestBody,
    );

    print('========== 📥 ADD ALLERGY RESPONSE ==========');
    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');
    print('============================================');

    _handleResponse(response);
  }

  void _handleResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to add allergy');
    }
  }
}