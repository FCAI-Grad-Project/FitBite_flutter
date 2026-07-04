import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

typedef _ReqFn = Future<http.Response> Function(Map<String, String> headers);

class _Pending {
  final _ReqFn fn;
  final Completer<http.Response> completer;
  _Pending(this.fn, this.completer);
}

/// Central HTTP client.
/// All requests are serialized through a queue with a 200 ms gap between
/// each dispatch, keeping the app well under the server's rate limit.
/// A single 401 triggers a token refresh; a single 429 waits for the
/// Retry-After duration (default 3 s) then retries once.
class ApiClient {
  // ── Queue ────────────────────────────────────────────────────────────────
  static const _gapMs = 200;
  static final _queue = Queue<_Pending>();
  static bool _draining = false;

  static Future<http.Response> _enqueue(_ReqFn fn) {
    final c = Completer<http.Response>();
    _queue.add(_Pending(fn, c));
    _drain();
    return c.future;
  }

  static Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    while (_queue.isNotEmpty) {
      final req = _queue.removeFirst();
      try {
        req.completer.complete(await _dispatch(req.fn));
      } catch (e, s) {
        req.completer.completeError(e, s);
      }
      if (_queue.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: _gapMs));
      }
    }
    _draining = false;
  }

  // ── Dispatch (401 refresh + 429 backoff) ─────────────────────────────────
  static Future<http.Response> _dispatch(_ReqFn fn) async {
    var r = await fn(await _headers());

    if (r.statusCode == 401 && await _tryRefresh()) {
      r = await fn(await _headers());
    }

    if (r.statusCode == 429) {
      final wait = _retryAfter(r);
      debugPrint('ApiClient: 429 — waiting ${wait.inSeconds}s then retrying');
      await Future.delayed(wait);
      r = await fn(await _headers());
    }

    return r;
  }

  static Duration _retryAfter(http.Response r) {
    final v = r.headers['retry-after'];
    final secs = v != null ? int.tryParse(v) : null;
    return Duration(seconds: secs ?? 3);
  }

  // ── Auth helpers ─────────────────────────────────────────────────────────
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
      // The server explicitly rejected the refresh token — it really is
      // invalid, so clear it.
      debugPrint('ApiClient: refresh rejected by server (${response.statusCode})');
      await prefs.remove('access_token');
      await prefs.remove('refresh_token');
      return false;
    } catch (e) {
      // A network blip/timeout/DNS hiccup during the refresh call itself
      // is not the same as the server rejecting the token — leave the
      // still-potentially-valid tokens in place so a later request can
      // retry, instead of silently logging the user out.
      debugPrint('ApiClient: refresh call failed (not a rejection) — $e');
      return false;
    }
  }

  // ── Token access for multipart requests ─────────────────────────────────
  static Future<String> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') ?? '';
  }

  // ── Public API ────────────────────────────────────────────────────────────
  static const _timeout = Duration(seconds: 15);

  static Future<http.Response> get(Uri uri) =>
      _enqueue((h) => http.get(uri, headers: h).timeout(_timeout));

  static Future<http.Response> post(Uri uri, {Object? body}) =>
      _enqueue((h) => http.post(uri, headers: h, body: body).timeout(_timeout));

  static Future<http.Response> put(Uri uri, {Object? body}) =>
      _enqueue((h) => http.put(uri, headers: h, body: body).timeout(_timeout));

  static Future<http.Response> patch(Uri uri, {Object? body}) =>
      _enqueue((h) => http.patch(uri, headers: h, body: body).timeout(_timeout));

  static Future<http.Response> delete(Uri uri) =>
      _enqueue((h) => http.delete(uri, headers: h).timeout(_timeout));

  static Future<http.Response> deleteWithBody(Uri uri, {String? body}) =>
      _enqueue((h) async {
        final req = http.Request('DELETE', uri)..headers.addAll(h);
        if (body != null) req.body = body;
        return http.Response.fromStream(await req.send().timeout(_timeout));
      });
}
