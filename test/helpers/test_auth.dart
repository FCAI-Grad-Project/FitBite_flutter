import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/core/constants/api_constants.dart';

/// `flutter test` always initializes a Flutter test binding that installs a
/// fake `HttpOverrides` making every HTTP request return 400 (for test
/// determinism) — regardless of which test package is imported. These
/// service-cache tests are integration tests that need the real backend, so
/// call this once (e.g. in `setUpAll`) to restore genuine networking for
/// the test isolate.
void enableRealNetworkForTests() {
  HttpOverrides.global = null;
}

/// Logs in against the real backend using the seeded test account defined
/// in Backend/prisma/seed.ts (`user@app.com` / `User@123456` — not a real
/// user's credentials, a fixture the backend creates on every `prisma db
/// seed` run) and stores the resulting tokens via SharedPreferences' test
/// mock, so every service under test (which all read `access_token` from
/// SharedPreferences, same as the running app) authenticates exactly the
/// way it would on-device.
///
/// These are integration-style tests: they hit the real backend rather than
/// a mock, because the app's services call `package:http`'s top-level
/// functions directly rather than through an injectable client, so there is
/// no seam to mock without changing production code. Requires the backend
/// to be reachable at [ApiConstants.baseUrl].
Future<void> signInTestUser() async {
  final response = await http.post(
    Uri.parse('${ApiConstants.baseUrl}/api/auth/login'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'email': 'user@app.com', 'password': 'User@123456'}),
  );
  final body = jsonDecode(response.body) as Map<String, dynamic>;
  if (response.statusCode != 200 || body['success'] != true) {
    throw StateError('Test login failed (${response.statusCode}): ${response.body}');
  }
  final data = body['data'] as Map<String, dynamic>;
  SharedPreferences.setMockInitialValues({
    'access_token': data['access_token'] as String,
    'refresh_token': data['refresh_token'] as String,
  });
}
