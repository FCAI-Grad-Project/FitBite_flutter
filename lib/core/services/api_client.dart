import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

/// Central HTTP client — adds auth headers automatically and retries once
/// after refreshing the token on a 401 response.
class ApiClient {
  static Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token') ?? '';
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<bool> _tryRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final refreshToken = prefs.getString('refresh_token');
    if (refreshToken == null) return false;
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/api/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];
        await prefs.setString('access_token', data['access_token'] as String);
        await prefs.setString('refresh_token', data['refresh_token'] as String);
        debugPrint('ApiClient: token refreshed');
        return true;
      }
    } catch (e) {
      debugPrint('ApiClient: refresh failed — $e');
    }
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    return false;
  }

  static Future<http.Response> get(Uri uri) async {
    var r = await http.get(uri, headers: await _headers());
    if (r.statusCode == 401 && await _tryRefresh()) {
      r = await http.get(uri, headers: await _headers());
    }
    return r;
  }

  static Future<http.Response> post(Uri uri, {Object? body}) async {
    var r = await http.post(uri, headers: await _headers(), body: body);
    if (r.statusCode == 401 && await _tryRefresh()) {
      r = await http.post(uri, headers: await _headers(), body: body);
    }
    return r;
  }

  static Future<http.Response> put(Uri uri, {Object? body}) async {
    var r = await http.put(uri, headers: await _headers(), body: body);
    if (r.statusCode == 401 && await _tryRefresh()) {
      r = await http.put(uri, headers: await _headers(), body: body);
    }
    return r;
  }

  static Future<http.Response> delete(Uri uri) async {
    var r = await http.delete(uri, headers: await _headers());
    if (r.statusCode == 401 && await _tryRefresh()) {
      r = await http.delete(uri, headers: await _headers());
    }
    return r;
  }

  static Future<http.Response> deleteWithBody(Uri uri, {String? body}) async {
    Future<http.Response> send() async {
      final req = http.Request('DELETE', uri)
        ..headers.addAll(await _headers());
      if (body != null) req.body = body;
      return http.Response.fromStream(await req.send());
    }

    var r = await send();
    if (r.statusCode == 401 && await _tryRefresh()) {
      r = await send();
    }
    return r;
  }
}
