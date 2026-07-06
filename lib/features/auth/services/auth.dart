import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_constants.dart';
import '../models/user_model.dart';

class AuthService {
  final String baseUrl = ApiConstants.baseUrl;
  
  String? _accessToken;
  UserModel? _currentUser;

  // ── Authentication ──────────────────────────────────────────

  Future<AuthResponse> login(String email, String password) async {
    final url = Uri.parse("$baseUrl/api/auth/login");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email, "password": password}),
    ).timeout(const Duration(seconds: 15));

    final Map<String, dynamic> responseData = jsonDecode(response.body);

    if (response.statusCode == 200) {
      final authResponse = AuthResponse.fromJson(responseData);
      if (authResponse.success && authResponse.accessToken != null) {
        _accessToken = authResponse.accessToken;
        _currentUser = authResponse.user;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('access_token', authResponse.accessToken!);

        final refreshToken = responseData['data']?['refresh_token'];
        if (refreshToken != null) {
          await prefs.setString('refresh_token', refreshToken);
        }
      }
      return authResponse;
    } else {
      throw Exception(responseData['message'] ?? "Login failed");
    }
  }

  Future<AuthResponse> signup(String email, String password, String roleId) async {
    final url = Uri.parse("$baseUrl/api/auth/register");

    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email,
        "password": password,
        "role_id": roleId,
      }),
    );

    final Map<String, dynamic> responseData = jsonDecode(response.body);
    return AuthResponse.fromJson(responseData);
  }

  // ── Email Verification ─────────────────────────────────────

  Future<void> verifyEmail(String token) async {
    final url = Uri.parse("$baseUrl/api/auth/verify-email");
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"token": token}),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? "Verification failed");
    }
  }

  Future<void> resendVerification(String email) async {
    final url = Uri.parse("$baseUrl/api/auth/req-email-verification");
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email}),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? "Failed to resend verification");
    }
  }

  // ── Password Management ────────────────────────────────────

  Future<void> forgotPassword(String email) async {
    final url = Uri.parse('$baseUrl/api/auth/forgot-password');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to send reset email.');
    }
  }

  Future<void> resetPassword(String token, String newPassword) async {
    final url = Uri.parse('$baseUrl/api/auth/reset-password');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'token': token,
        'new_password': newPassword,
      }),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Password reset failed');
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final url = Uri.parse('$baseUrl/api/auth/change-password');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_accessToken',
      },
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to change password');
    }
  }

  // ── Token Refresh ──────────────────────────────────────────

  Future<bool> tryTokenRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refresh_token');

    if (refreshToken == null) return false;

    final url = Uri.parse("$baseUrl/api/auth/refresh");
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"refresh_token": refreshToken}),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)['data'];
      _accessToken = data['access_token'];
      await prefs.setString('access_token', data['access_token']);
      await prefs.setString('refresh_token', data['refresh_token']);
      return true;
    }

    if (response.statusCode == 401) {
      // Server explicitly rejected the refresh token — it really is invalid.
      await logout();
      return false;
    }

    // Any other status (500/502/503/etc.) is a transient server problem, not
    // proof the refresh token is invalid — leave the tokens in place so a
    // later attempt can succeed instead of forcing the user to log in again.
    return false;
  }

  // ── Session Management ──────────────────────────────────────

  UserModel? get currentUser => _currentUser;
  String? get token => _accessToken;
  bool isLoggedIn() => _accessToken != null;

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refresh_token');

    if (refreshToken != null) {
      try {
        await http.post(
          Uri.parse("$baseUrl/api/auth/logout"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"refresh_token": refreshToken}),
        );
      } catch (_) {}
    }

    _accessToken = null;
    _currentUser = null;
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }
}
