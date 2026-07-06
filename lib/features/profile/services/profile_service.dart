// lib/features/profile/services/profile_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../models/profile_model.dart';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'settings_service.dart';
import '../../../core/services/dashboard_preload_cache.dart';
import '../../Log/services/ingredient_service.dart';
import '../../Log/services/meal_service.dart';
import '../../Log/services/favourite_service.dart';
import '../../Log/services/log_service.dart';
import '../../nutration/services/goals_service.dart';
import '../../nutration/services/user_settings_service.dart';
import '../../nutration/services/body_service.dart';
import '../../nutration/services/water_service.dart';
import '../../meal_plan/services/meal_plan_service.dart';
import '../../recipes/service/recipe_service.dart';




class ProfileService2 {
  final String baseUrl = ApiConstants.baseUrl;

  // Read repeatedly by profile_cubit.dart (5 call sites) on nearly every
  // cubit action. Cached here (self-contained: invalidated by this same
  // class's updateProfile) — separate from setup/service/profile_service.dart's
  // ProfileService.getMe(), which Home reads and which is intentionally left
  // uncached since its writes go through this different class.
  static UserProfile2? _cached;

  static void clearCache() => _cached = null;

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ?? '';
    return token;
  }

  // 📥 جلب البروفايل
  Future<UserProfile2> getProfile() async {
    final cached = _cached;
    if (cached != null) return cached;

    final token = await _getToken();
    if (token.isEmpty) {
      throw Exception('User not authenticated');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/users/me'),
      headers: {'Authorization': 'Bearer $token'},
    );


    final profile = _handleResponse(response);
    _cached = profile;
    return profile;
  }

  // 📤 تحديث البروفايل (بـ userId من الـ Cubit)
  Future<ProfileData2> updateProfile(ProfileData2 profileData, String userId) async {
    final token = await _getToken();
    if (token.isEmpty) {
      throw Exception('User not authenticated');
    }

    final requestBody = {
      ...profileData.toJson(),
      'user_id': userId,
    };

    // ✅ التحقق التفصيلي من كل حقل


    final response = await http.put(
      Uri.parse('$baseUrl/api/users/me/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(requestBody),
    );


    final body = _handleRawResponse(response);
    _cached = null;
    return ProfileData2.fromJson(body['data']['profile']);
  }

  // ========== Helper Methods ==========

  UserProfile2 _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      return UserProfile2.fromJson(body['data']);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to fetch profile');
    }
  }

  Map<String, dynamic> _handleRawResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Request failed');
    }
  }
}

class GoalService2 {
  final String baseUrl = ApiConstants.baseUrl;

  // Same reasoning as ProfileService2._cached above: read repeatedly by
  // profile_cubit.dart, cached here self-contained (invalidated by this
  // class's own updateGoals/recalculateGoals) — separate from
  // nutration/services/goals_service.dart's already-cached GoalsService,
  // which Home/meal-plan read and whose writes go through that other class.
  static UserGoals2? _cached;

  static void clearCache() => _cached = null;

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  // 📥 جلب الأهداف
  Future<UserGoals2> getGoals() async {
    final cached = _cached;
    if (cached != null) return cached;

    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final response = await http.get(
      Uri.parse('$baseUrl/api/users/me/goals'),
      headers: {'Authorization': 'Bearer $token'},
    );


    final goals = _handleResponse(response);
    _cached = goals;
    return goals;
  }

  // 📤 تحديث الأهداف (بـ userId من الـ Cubit)
  Future<UserGoals2> updateGoals(UserGoals2 goals) async {
    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final requestBody = goals.toJson();


    final response = await http.put(
      Uri.parse('$baseUrl/api/users/me/goals'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(requestBody),
    );


    // Unlike GET (whose `data` IS the goals object), PUT's response nests
    // it one level deeper as `data.goals`. Reusing _handleResponse's flat
    // parsing here silently produced a UserGoals2 with every field null,
    // which then got cached and poisoned every screen reading goals until
    // the next uncached GET happened to overwrite it.
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to update goals');
    }
    final body = jsonDecode(response.body);
    final updated = UserGoals2.fromJson(body['data']['goals']);
    _cached = updated;
    // GoalsService (nutration module) duplicates this same /me/goals
    // resource behind its own static cache for Home/meal-plan/see-nutrition.
    // Without this, those screens kept serving pre-update goals until logout
    // cleared every cache, even after a manual pull-to-refresh.
    GoalsService.clearCache();
    return updated;
  }

  // 🔄 إعادة حساب الأهداف
  Future<void> recalculateGoals() async {
    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/me/goals/recalculate'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );


    _handleRecalculateResponse(response);
    _cached = null;
    // See updateGoals above — same cross-module cache duplication.
    GoalsService.clearCache();
  }

  // ========== Helper Methods ==========

  UserGoals2 _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      return UserGoals2.fromJson(body['data']);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to fetch goals');
    }
  }

  void _handleRecalculateResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to recalculate goals');
    }
  }
}

class AvatarService2 {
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


    final request = http.MultipartRequest(
      'PUT',
      Uri.parse('$baseUrl/api/users/me/avatar'),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'),
      ));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);


    final imageUrl = _handleResponse(response);
    // ProfileService2._cached would otherwise keep serving the pre-upload
    // profile (with the old image_url) to every screen that reads it via
    // ProfileCubit2, until something else happens to invalidate it.
    ProfileService2.clearCache();
    return imageUrl;
  }

  Future<void> deleteAvatar() async {
    final token = await _getToken();
    if (token.isEmpty) {
      throw Exception('User not authenticated');
    }

    final response = await http.delete(
      Uri.parse('$baseUrl/api/users/me/avatar'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to remove avatar');
    }
    ProfileService2.clearCache();
  }

  String _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final imageUrl = body['data']['image_url'] as String;
      return imageUrl;
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to upload avatar');
    }
  }
}

class AllergyService2 {
  final String baseUrl = ApiConstants.baseUrl;

  // قائمة الحساسيات المعروفة (للعرض في الـ UI)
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

  // These have no call sites today, but resolve from _catalogCache first
  // (real, current IDs) rather than commonAllergies (stale IDs from an old
  // seed run) — matching the sibling AllergyService in the setup flow,
  // which hit the exact "Foreign key constraint failed" bug this avoids.
  static String? getAllergyIdByName(String name) {
    final source = _catalogCache ?? commonAllergies
        .map((e) => Allergy2(id: e['id']!, name: e['name']!, description: e['description']))
        .toList();
    for (final a in source) {
      if (a.name.toLowerCase() == name.toLowerCase()) return a.id;
    }
    return null;
  }

  static String getAllergyNameById(String id) {
    final source = _catalogCache ?? commonAllergies
        .map((e) => Allergy2(id: e['id']!, name: e['name']!, description: e['description']))
        .toList();
    for (final a in source) {
      if (a.id == id) return a.name;
    }
    return id;
  }

  // The user's own allergy list, read repeatedly by allergy_cubit.dart (3
  // call sites). Cached self-contained, invalidated on add/remove below.
  static List<UserAllergy2>? _cached;

  // The full allergy catalog (id/name/description) for the "pick an
  // allergy" UI. `commonAllergies` above hardcodes IDs from an old seed
  // run that don't match every environment's DB (addAllergy 404s with a
  // foreign-key error against a re-seeded backend) — this fetches the
  // live catalog from the server instead, so the IDs are always correct.
  // Read-only reference data, cached for the app session.
  static List<Allergy2>? _catalogCache;

  static void clearCache() {
    _cached = null;
    _catalogCache = null;
  }

  // 📥 جلب كتالوج الحساسيات الكامل (بالـ IDs الحقيقية من السيرفر)
  Future<List<Allergy2>> getAllergyCatalog() async {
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
      final catalog = list.map((e) => Allergy2.fromJson(e)).toList();
      _catalogCache = catalog;
      return catalog;
    }
    final error = jsonDecode(response.body);
    throw Exception(error['message'] ?? 'Failed to fetch allergy catalog');
  }

  Future<String> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  // 📥 جلب حساسيات المستخدم
  Future<List<UserAllergy2>> getAllergies() async {
    final cached = _cached;
    if (cached != null) return cached;

    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final response = await http.get(
      Uri.parse('$baseUrl/api/users/me/allergies'),
      headers: {'Authorization': 'Bearer $token'},
    );

    final allergies = _handleGetResponse(response);
    _cached = allergies;
    return allergies;
  }

  // 📤 إضافة حساسية
  Future<void> addAllergy(String allergyId, String severity) async {
    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final severityUpper = severity.toUpperCase();
    final allergyName = getAllergyNameById(allergyId);

    final requestBody = jsonEncode({
      'allergy_id': allergyId,
      'severity': severityUpper,
    });

    final response = await http.post(
      Uri.parse('$baseUrl/api/users/me/allergies'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: requestBody,
    );

    _handleResponse(response, allergyName);
    _cached = null;
  }

  // 🗑️ حذف حساسية
  Future<void> removeAllergy(String allergyId) async {
    final token = await _getToken();
    if (token.isEmpty) throw Exception('User not authenticated');

    final response = await http.delete(
      Uri.parse('$baseUrl/api/users/me/allergies/$allergyId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    _handleDeleteResponse(response);
    _cached = null;
  }

  // ========== Helper Methods ==========

  List<UserAllergy2> _handleGetResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body);
      final list = body['data']['allergies'] as List;
      return list.map((e) => UserAllergy2.fromJson(e)).toList();
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to fetch allergies');
    }
  }

  void _handleResponse(http.Response response, [String allergyName = '']) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to add allergy');
    }
  }

  void _handleDeleteResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to remove allergy');
    }
  }
}

class LogoutService {
  final String baseUrl = ApiConstants.baseUrl;

  Future<String> _getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('refresh_token') ?? '';
  }

  Future<void> _clearLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user_id');
    await prefs.remove('profile_completed');
    _clearAllServiceCaches();
  }

  // All the in-memory service caches added across the app are static, so
  // they'd otherwise survive a logout and leak the previous user's data
  // (meals, goals, log history, profile, ...) into the next login on the
  // same running app instance.
  void _clearAllServiceCaches() {
    ProfileService2.clearCache();
    GoalService2.clearCache();
    AllergyService2.clearCache();
    SettingsService.clearCache();
    DashboardPreloadCache.clear();
    IngredientService.clearCache();
    MealService.clearCache();
    FavouriteService.clearCache();
    LogService.clearCache();
    GoalsService.clearCache();
    UserSettingsService.clearCache();
    BodyService.clearCache();
    WaterService.clearCache();
    MealPlanService.clearCache();
    MealsApiService.clearCache();
  }

  Future<void> logout() async {

    final refreshToken = await _getRefreshToken();

    if (refreshToken.isEmpty) {
      await _clearLocalData();
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/logout'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'refresh_token': refreshToken,
        }),
      );


      if (response.statusCode == 200) {
      } else {
      }
    } catch (e) {
    }

    // ✅ في كل الأحوال امسحي محلياً
    await _clearLocalData();
  }
}
