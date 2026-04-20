import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  final String baseUrl = "http://10.0.2.2:3000"; // For Android Emulator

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
        print("Login successful!");
        print("Access token: ${data['access_token']}");
        print("User: ${data['user']}");
        return data;
      } else {
        throw Exception("Invalid response format");
      }
    } else {
      try {
        final errorBody = jsonDecode(response.body);

        if (response.statusCode == 401) {
          throw Exception("Invalid email or password. Please try again.");
        }

        final errorMessage = errorBody['message'] ?? "Login failed";
        throw Exception(errorMessage);
      } catch (e) {
        throw Exception("Login failed: ${response.body}");
      }
    }
  }

  // FIXED: Make sure email is sent correctly
  Future<Map<String, dynamic>> signup(String email, String password, String roleId) async {
    final url = Uri.parse("$baseUrl/api/auth/register");

    print("=== SIGNUP ATTEMPT ===");
    print("URL: $url");
    print("Email being sent: '$email'");  // Debug: See what email is being sent
    print("Password being sent: '$password'");
    print("Role ID: $roleId");

    // IMPORTANT: Make sure email is a valid email format
    if (!email.contains('@') || !email.contains('.')) {
      throw Exception("Please enter a valid email address (e.g., name@example.com)");
    }

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "email": email.trim().toLowerCase(),  // Ensure email is trimmed and lowercase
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

        if (response.statusCode == 429) {
          throw Exception("Too many requests. Please wait a few minutes.");
        }

        final errorMessage = errorBody['message'] ?? "Signup failed";
        throw Exception(errorMessage);
      } catch (e) {
        throw Exception("Signup failed: ${response.body}");
      }
    }
  }
}