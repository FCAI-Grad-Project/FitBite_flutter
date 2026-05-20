import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';
import '../models/profile_model.dart';

class ProfileService {
  final String baseUrl = ApiConstants.baseUrl;

  bool _isSuccess(int code) => code >= 200 && code < 300;

  /// GET /api/users/me
  Future<UserProfileData> getMe() async {
    final uri = Uri.parse('$baseUrl/api/users/me');
    try {
      final response = await ApiClient.get(uri);
      debugPrint('getMe status: ${response.statusCode}');
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        return UserProfileData.fromJson(res['data'] as Map<String, dynamic>);
      }
      throw Exception(res['message'] ?? 'HTTP ${response.statusCode}');
    } catch (e) {
      debugPrint('Error fetching profile: $e');
      throw Exception(e.toString());
    }
  }

  /// PUT /api/users/me
  Future<UserProfileData> updateMe(UserProfileData data) async {
    final uri = Uri.parse('$baseUrl/api/users/me');
    try {
      final response = await ApiClient.put(uri, body: jsonEncode(data.toUpdateJson()));
      debugPrint('updateMe status: ${response.statusCode}');
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      if (_isSuccess(response.statusCode)) {
        return UserProfileData.fromJson(res['data'] as Map<String, dynamic>);
      }
      throw Exception(res['message'] ?? 'HTTP ${response.statusCode}');
    } catch (e) {
      debugPrint('Error updating profile: $e');
      throw Exception(e.toString());
    }
  }
}
