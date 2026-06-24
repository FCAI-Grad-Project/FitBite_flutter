import 'dart:convert';
import '../../../core/services/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/chat_models.dart';

class ChatService {
  static const _base = ApiConstants.baseUrl;

  bool _ok(int code) => code >= 200 && code < 300;

  Future<List<ChatSession>> listSessions({int page = 1, int limit = 20}) async {
    final r = await ApiClient.get(
      Uri.parse('$_base/api/chat/sessions?page=$page&limit=$limit'),
    );
    if (_ok(r.statusCode)) {
      final data = jsonDecode(r.body)['data'];
      final list = data['sessions'] as List<dynamic>;
      return list.map((e) => ChatSession.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<ChatSession?> createSession(String title) async {
    final r = await ApiClient.post(
      Uri.parse('$_base/api/chat/sessions'),
      body: jsonEncode({'title': title}),
    );
    if (_ok(r.statusCode)) {
      final data = jsonDecode(r.body)['data'];
      return ChatSession.fromJson(data as Map<String, dynamic>);
    }
    return null;
  }

  Future<bool> renameSession(String id, String title) async {
    final r = await ApiClient.patch(
      Uri.parse('$_base/api/chat/sessions/$id'),
      body: jsonEncode({'title': title}),
    );
    return _ok(r.statusCode);
  }

  Future<bool> deleteSession(String id) async {
    final r = await ApiClient.delete(Uri.parse('$_base/api/chat/sessions/$id'));
    return _ok(r.statusCode);
  }

  Future<List<ChatMessage>> getMessages(
    String sessionId, {
    int page = 1,
    int limit = 50,
  }) async {
    final r = await ApiClient.get(
      Uri.parse('$_base/api/chat/sessions/$sessionId/messages?page=$page&limit=$limit'),
    );
    if (_ok(r.statusCode)) {
      final data = jsonDecode(r.body)['data'];
      final list = data['interactions'] as List<dynamic>;
      return list.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  Future<({bool success, String? error})> reportInteraction(
    String interactionId,
    String reason, {
    String? details,
  }) async {
    final body = <String, dynamic>{'reason': reason};
    if (details != null && details.isNotEmpty) body['details'] = details;

    final r = await ApiClient.post(
      Uri.parse('$_base/api/chat/interactions/$interactionId/report'),
      body: jsonEncode(body),
    );

    if (_ok(r.statusCode)) return (success: true, error: null);

    final msg = jsonDecode(r.body)['message'] as String? ?? 'Failed';
    return (success: false, error: msg);
  }
}
