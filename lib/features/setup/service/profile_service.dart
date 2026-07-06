// lib/features/setup/service/services.dart
// lib/features/setup/service/services.dart



import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/utils/app_logger.dart';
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

    AppLogger.d('========== 📤 PROFILE SETUP REQUEST ==========');
    AppLogger.d('URL: $baseUrl/api/users/user/profile/setup');
    AppLogger.d('Request Body: $requestBody');
    AppLogger.d('==============================================');

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/user/profile/setup'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: requestBody,
    );

    AppLogger.d('========== 📥 PROFILE SETUP RESPONSE ==========');
    AppLogger.d('Status Code: ${response.statusCode}');
    AppLogger.d('Response Body: ${response.body}');
    AppLogger.d('===============================================');

    final body = _handleResponse(response);
    return ProfileSetupResult.fromJson(body);
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final body = jsonDecode(response.body);
      // Extract Prisma error code from errors array if present
      final errors = body['errors'] as List?;
      final prismaCode = errors != null && errors.isNotEmpty
          ? errors[0]['code'] as String?
          : null;
      final message = body['message'] as String? ??
          body['error'] as String? ??
          'Failed to setup profile';
      throw Exception(prismaCode != null ? '$message [code:$prismaCode]' : message);
    }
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
      } else if (response.statusCode == 401 || response.statusCode == 404) {
        return null; // token invalid, expired, or user no longer exists in DB
      }
      // Any other status (500/502/503/403/etc.) is a server-side/transient
      // problem, not proof the profile doesn't exist — throw so the caller
      // retries/falls back instead of wrongly routing a real user into setup.
      throw Exception('Unexpected status ${response.statusCode} from /api/users/me');
    } catch (_) {
      rethrow;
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

    AppLogger.d('========== 📤 AVATAR UPLOAD REQUEST ==========');
    AppLogger.d('URL: $baseUrl/api/users/me/avatar');
    AppLogger.d('File: ${imageFile.path}');
    AppLogger.d('==============================================');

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

    AppLogger.d('========== 📥 AVATAR UPLOAD RESPONSE ==========');
    AppLogger.d('Status Code: ${response.statusCode}');
    AppLogger.d('Response Body: ${response.body}');
    AppLogger.d('===============================================');

    final body = _handleResponse(response);
    final data = body['data'] as Map<String, dynamic>;

    AppLogger.d('✅ Avatar uploaded successfully! URL: ${data['image_url']}');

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

  // Hardcoded fallback with IDs from an old seed run — kept only as a
  // last resort if getAllergyCatalog() hasn't loaded yet (e.g. offline).
  // Prefer _catalogCache below, which has the real, current IDs.
  static const List<Map<String, String>> commonAllergies = [
    {'id': 'cmqpcvqfe000b4eqwhkvgi502', 'name': 'Gluten', 'description': 'Wheat, barley, rye, and related grains'},
    {'id': 'cmqpcvqfe000c4eqwexb9fy3n', 'name': 'Eggs', 'description': 'Hen eggs and egg-derived products'},
    {'id': 'cmqpcvqff000d4eqw4lcad2tq', 'name': 'Dairy', 'description': 'Milk and dairy products'},
    {'id': 'cmqpcvqff000e4eqwzesruyx7', 'name': 'Nuts', 'description': 'Tree nuts including almonds, walnuts, cashews'},
    {'id': 'cmqpcvqff000f4eqwofnvkkii', 'name': 'Peanuts', 'description': 'Peanuts and peanut products'},
    {'id': 'cmqpcvfg000g4eqwjyeu6yt4', 'name': 'Shellfish', 'description': 'Shrimp, crab, lobster, and mollusks'},
    {'id': 'cmqpcvfg000h4eqwfnc4b4e2', 'name': 'Fish', 'description': 'Finned fish such as salmon, tuna, cod'},
    {'id': 'cmqpcvfn000i4eqwy2rikvac', 'name': 'Soy', 'description': 'Soybeans and soy-derived products'},
  ];

  // The real catalog fetched from the server (correct, current IDs).
  // Populated by getAllergyCatalog(), read synchronously by
  // getAllergyIdByName/getAllergyNameById below so existing call sites
  // (which aren't async) keep working once this has loaded.
  static List<Map<String, String>>? _catalogCache;

  static String? getAllergyIdByName(String name) {
    final source = _catalogCache ?? commonAllergies;
    final allergy = source.firstWhere(
          (a) => a['name']?.toLowerCase() == name.toLowerCase(),
      orElse: () => {},
    );
    return allergy['id'];
  }

  static String getAllergyNameById(String id) {
    final source = _catalogCache ?? commonAllergies;
    final allergy = source.firstWhere(
          (a) => a['id'] == id,
      orElse: () => {'name': id},
    );
    return allergy['name']!;
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  // 📥 جلب كتالوج الحساسيات الحقيقي من السيرفر (IDs صحيحة)
  Future<List<Map<String, String>>> getAllergyCatalog() async {
    final cached = _catalogCache;
    if (cached != null) return cached;

    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final response = await http.get(
      Uri.parse('$baseUrl/api/users/allergies'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final list = body['data']['allergies'] as List;
      final catalog = list
          .map((e) => {
                'id': (e['id'] ?? '').toString(),
                'name': (e['name'] ?? '').toString(),
                'description': (e['description'] ?? '').toString(),
              })
          .toList();
      _catalogCache = catalog;
      return catalog;
    }
    final error = jsonDecode(response.body);
    throw Exception(error['message'] ?? 'Failed to fetch allergy catalog');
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

    AppLogger.d('========== 📤 ALLERGY ADD REQUEST ==========');
    AppLogger.d('Allergy: $allergyName (ID: $allergyId)');
    AppLogger.d('Severity: $severityUpper');
    AppLogger.d('=============================================');

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/me/allergies'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: requestBody,
    );

    AppLogger.d('========== 📥 ALLERGY ADD RESPONSE ==========');
    AppLogger.d('Status Code: ${response.statusCode}');
    AppLogger.d('Response Body: ${response.body}');
    AppLogger.d('=============================================');

    _handleResponse(response, allergyName);
  }

  void _handleResponse(http.Response response, [String allergyName = '']) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      AppLogger.d('✅ Allergy added successfully: $allergyName');
    } else {
      final error = jsonDecode(response.body);
      AppLogger.d('❌ Failed to add allergy: $allergyName');
      throw Exception(error['message'] ?? 'Failed to add allergy');
    }
  }
}