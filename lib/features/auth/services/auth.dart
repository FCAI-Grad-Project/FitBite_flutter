import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/constants/api_constants.dart';

class AuthService {
  final String baseUrl = ApiConstants.baseUrl;

  // Store tokens in memory
  String? _accessToken;
  String? _refreshToken;

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse("$baseUrl/api/auth/login");

    print("=== LOGIN ATTEMPT ===");
    print("URL: $url");
    print("Email: $email");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "email": email,
        "password": password,
      }),
    );

    print("Response status: ${response.statusCode}");
    print("Response body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);

      if (responseData['success'] == true && responseData['data'] != null) {
        final Map<String, dynamic> data = responseData['data'];

        // Store tokens
        _accessToken = data['access_token'];
        _refreshToken = data['refresh_token'];

        print("Login successful!");
        print("Access token: ${_accessToken}");
        print("Refresh token: ${_refreshToken}");
        print("User: ${data['user']}");

        return data;
      } else {
        throw Exception("Invalid response format");
      }
    } else {
      // Handle different error status codes
      try {
        final errorBody = jsonDecode(response.body);

        // Check for 401 Unauthorized - wrong credentials
        if (response.statusCode == 401) {
          // Check if email exists by attempting to check via signup pattern
          final emailExists = await _checkEmailExists(email);

          if (emailExists == true) {
            throw Exception("incorrect_password");
          } else if (emailExists == false) {
            throw Exception("email_not_found");
          } else {
            throw Exception("Invalid email or password");
          }
        }

        // Handle rate limiting
        if (response.statusCode == 429) {
          throw Exception("Too many attempts. Please wait a few minutes.");
        }

        final errorMessage = errorBody['message'] ?? "Login failed";
        throw Exception(errorMessage);

      } catch (e) {
        if (e.toString().contains("incorrect_password") ||
            e.toString().contains("email_not_found") ||
            e.toString().contains("Invalid email or password")) {
          rethrow;
        }
        print("Error parsing response: $e");
        throw Exception("Connection error. Please check your internet connection.");
      }
    }
  }

  // NEW: Refresh token method
  Future<String?> refreshToken() async {
    if (_refreshToken == null) {
      print("No refresh token available");
      return null;
    }

    final url = Uri.parse("$baseUrl/api/auth/refresh");

    print("=== REFRESHING TOKEN ===");
    print("URL: $url");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "refresh_token": _refreshToken,
      }),
    );

    print("Refresh response status: ${response.statusCode}");
    print("Refresh response body: ${response.body}");

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);

      if (responseData['success'] == true && responseData['data'] != null) {
        final Map<String, dynamic> data = responseData['data'];

        // Update tokens
        _accessToken = data['access_token'];

        // Some backends also rotate refresh tokens
        if (data['refresh_token'] != null) {
          _refreshToken = data['refresh_token'];
        }

        print("Token refreshed successfully!");
        print("New access token: $_accessToken");

        return _accessToken;
      }
    }

    // If refresh fails, clear tokens
    if (response.statusCode == 401 || response.statusCode == 403) {
      print("Refresh token expired or invalid");
      _accessToken = null;
      _refreshToken = null;
    }

    return null;
  }

  // NEW: Make authenticated request with auto-refresh
  Future<http.Response> authenticatedRequest(
      Future<http.Response> Function() request,
      ) async {
    // Make the request
    var response = await request();

    // If unauthorized, try to refresh token and retry
    if (response.statusCode == 401) {
      print("Access token expired, attempting refresh...");

      final newToken = await refreshToken();

      if (newToken != null) {
        // Retry the request with new token
        print("Retrying request with new token...");
        response = await request();
      }
    }

    return response;
  }

  // NEW: Convenience method for GET requests with authentication
  Future<http.Response> get(String endpoint) async {
    return authenticatedRequest(() async {
      return await http.get(
        Uri.parse("$baseUrl$endpoint"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_accessToken",
        },
      );
    });
  }

  // NEW: Convenience method for POST requests with authentication
  Future<http.Response> post(String endpoint, Map<String, dynamic> body) async {
    return authenticatedRequest(() async {
      return await http.post(
        Uri.parse("$baseUrl$endpoint"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_accessToken",
        },
        body: jsonEncode(body),
      );
    });
  }

  // NEW: Convenience method for PUT requests with authentication
  Future<http.Response> put(String endpoint, Map<String, dynamic> body) async {
    return authenticatedRequest(() async {
      return await http.put(
        Uri.parse("$baseUrl$endpoint"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_accessToken",
        },
        body: jsonEncode(body),
      );
    });
  }

  // NEW: Convenience method for DELETE requests with authentication
  Future<http.Response> delete(String endpoint) async {
    return authenticatedRequest(() async {
      return await http.delete(
        Uri.parse("$baseUrl$endpoint"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $_accessToken",
        },
      );
    });
  }

  // Helper method to check if email exists in database
  Future<bool?> _checkEmailExists(String email) async {
    try {
      // Try to check via signup endpoint approach
      final url = Uri.parse("$baseUrl/api/auth/register");

      // Attempt a quick check with a dummy request
      // This is not perfect but works as a fallback
      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "email": email,
          "password": "temp_check_password_123",
          "role_id": "user",
        }),
      ).timeout(const Duration(seconds: 3));

      // If we get a conflict (409) or email exists error, email exists
      if (response.statusCode == 409) {
        return true;
      }

      // Check response body for email exists message
      try {
        final body = jsonDecode(response.body);
        if (body['message'] != null &&
            body['message'].toString().toLowerCase().contains('email already exists')) {
          return true;
        }
      } catch (e) {
        // Ignore parsing errors
      }

      return false;

    } catch (e) {
      print("Error checking email existence: $e");
      return null;
    }
  }
/////////////////////   sign up
  Future<Map<String, dynamic>> signup(String email, String password, String roleId) async {
    final url = Uri.parse("$baseUrl/api/auth/register");

    print("=== SIGNUP ATTEMPT ===");
    print("URL: $url");
    print("Email: $email");
    print("Role ID: $roleId");

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "email": email,
        "password": password,
        "role_id": roleId,
      }),
    );

    print("Response status: ${response.statusCode}");
    print("Response body: ${response.body}");

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      if (responseData['success'] == true && responseData['data'] != null) {
        return responseData['data'];
      } else {
        return responseData;
      }
    } else {
      try {
        final errorBody = jsonDecode(response.body);

        // Handle specific error cases for signup
        if (response.statusCode == 409) {
          throw Exception("email_already_exists");
        }

        if (response.statusCode == 429) {
          throw Exception("Too many requests. Please wait a few minutes.");
        }

        if (errorBody['message'] != null) {
          if (errorBody['message'].toString().toLowerCase().contains('email already exists')) {
            throw Exception("email_already_exists");
          }
          throw Exception(errorBody['message']);
        } else {
          throw Exception("Signup failed. Please try again.");
        }
      } catch (e) {
        if (e.toString().contains("email_already_exists")) {
          rethrow;
        }
        throw Exception("Signup failed: ${response.body}");
      }
    }
  }
/////////       forget pass
  Future<void> forgotPassword(String email) async {
    final url = Uri.parse('$baseUrl/api/auth/forgot-password');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(data['message'] ?? 'Failed to send reset email.');
    }
  }

  // Get stored access token
  String? getAccessToken() => _accessToken;

  // Get stored refresh token
  String? getRefreshToken() => _refreshToken;

  // Check if user is logged in
  bool isLoggedIn() => _accessToken != null && _refreshToken != null;

  // Logout - clear tokens
  void logout() {
    _accessToken = null;
    _refreshToken = null;
    print("User logged out, tokens cleared");
  }
}