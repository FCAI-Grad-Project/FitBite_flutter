// lib/features/setup/service/services.dart
// lib/features/setup/service/services.dart

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../models/profile_models.dart';
import 'package:http_parser/http_parser.dart';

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

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? error['error'] ?? 'Failed to setup profile');
    }
  }
}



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
      ..files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'), // ✅ force JPEG
      ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print('========== 📥 AVATAR UPLOAD RESPONSE ==========');
    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');
    print('===============================================');

    final body = _handleResponse(response);
    final data = body['data'] as Map<String, dynamic>;

    print('✅ Avatar uploaded successfully! URL: ${data['image_url']}');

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

class AllergyService {
  final String baseUrl = ApiConstants.baseUrl;

  static const List<Map<String, String>> commonAllergies = [
    {'id': 'cmqjp7i3q000b4kjt4ayq8er0', 'name': 'Gluten', 'description': 'Wheat, barley, rye, and related grains'},
    {'id': 'cmqjp7i3q000c4kjtyj172lpr', 'name': 'Dairy', 'description': 'Milk and dairy products'},
    {'id': 'cmqjp7i3r000d4kjt0duaw794', 'name': 'Eggs', 'description': 'Hen eggs and egg-derived products'},
    {'id': 'cmqjp7i3u000e4kjtjgfh7dpc', 'name': 'Nuts', 'description': 'Tree nuts including almonds, walnuts, cashews'},
    {'id': 'cmqjp7i3v000f4kjtzlvulp02', 'name': 'Peanuts', 'description': 'Peanuts and peanut products'},
    {'id': 'cmqjp7i3w000g4kjtjly8k25y', 'name': 'Shellfish', 'description': 'Shrimp, crab, lobster, and mollusks'},
    {'id': 'cmqjp7i3x000h4kjt73wg81c9', 'name': 'Fish', 'description': 'Finned fish such as salmon, tuna, cod'},
    {'id': 'cmqjp7i48000i4kjt6enkmi2s', 'name': 'Soy', 'description': 'Soybeans and soy-derived products'},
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
    final allergyName = getAllergyNameById(allergyId);

    final requestBody = jsonEncode({
      'allergy_id': allergyId,
      'severity': severityUpper,
    });

    print('========== 📤 ALLERGY ADD REQUEST ==========');
    print('Allergy: $allergyName (ID: $allergyId)');
    print('Severity: $severityUpper');
    print('=============================================');

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/me/allergies'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: requestBody,
    );

    print('========== 📥 ALLERGY ADD RESPONSE ==========');
    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');
    print('=============================================');

    _handleResponse(response, allergyName);
  }

  void _handleResponse(http.Response response, [String allergyName = '']) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      print('✅ Allergy added successfully: $allergyName');
    } else {
      final error = jsonDecode(response.body);
      print('❌ Failed to add allergy: $allergyName');
      throw Exception(error['message'] ?? 'Failed to add allergy');
    }
  }
}