import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_client.dart';

enum WsStatus { disconnected, connecting, authenticating, connected, error }

class WsMessage {
  final String type;
  final Map<String, dynamic> raw;

  const WsMessage({required this.type, required this.raw});

  String? get content => raw['content'] as String?;
  String? get sessionId => raw['session_id'] as String?;
  String? get interactionId => raw['interaction_id'] as String?;
  String? get message => raw['message'] as String?;
  bool get isSuccess => raw['success'] == true;
}

class ChatWsService {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;

  final _messageCtrl = StreamController<WsMessage>.broadcast();
  final _statusCtrl = StreamController<WsStatus>.broadcast();

  Stream<WsMessage> get messages => _messageCtrl.stream;
  Stream<WsStatus> get status => _statusCtrl.stream;

  WsStatus _status = WsStatus.disconnected;
  WsStatus get currentStatus => _status;

  void _setStatus(WsStatus s) {
    _status = s;
    if (!_statusCtrl.isClosed) _statusCtrl.add(s);
  }

  Future<bool> connect() async {
    if (_status == WsStatus.connected || _status == WsStatus.connecting) return true;
    _setStatus(WsStatus.connecting);

    try {
      final wsUrl = ApiConstants.baseUrl
          .replaceFirst('http://', 'ws://')
          .replaceFirst('https://', 'wss://');
      _channel = WebSocketChannel.connect(Uri.parse('$wsUrl/api/chat/ws'));

      // Wait for the WebSocket handshake to complete before sending anything.
      await _channel!.ready;

      _sub = _channel!.stream.listen(
        _onData,
        onError: _onError,
        onDone: _onDone,
      );

      _setStatus(WsStatus.authenticating);
      final token = await ApiClient.getAccessToken();
      _send({'type': 'auth', 'token': token});

      // Wait up to 5 s for auth confirmation.
      // Server responds with {"type": "authenticated"} on success
      // or {"type": "error"} on failure.
      final confirmed = await messages.first.timeout(
        const Duration(seconds: 5),
        onTimeout: () => WsMessage(type: 'error', raw: {'message': 'auth timeout'}),
      );

      final isSuccess = confirmed.raw['success'] == true ||
          confirmed.type == 'auth_success' ||
          confirmed.type == 'authenticated';

      if (isSuccess) {
        _setStatus(WsStatus.connected);
        return true;
      } else {
        debugPrint('ChatWs: auth failed — type=${confirmed.type} msg=${confirmed.message}');
        _setStatus(WsStatus.error);
        return false;
      }
    } catch (e) {
      debugPrint('ChatWs: connect error — $e');
      _setStatus(WsStatus.error);
      return false;
    }
  }

  void sendChat(String content, {String? sessionId, String? mealId}) {
    final msg = <String, dynamic>{'type': 'chat', 'content': content};
    if (sessionId != null) msg['session_id'] = sessionId;
    if (mealId != null) msg['meal_id'] = mealId;
    _send(msg);
  }

  void ping() => _send({'type': 'ping'});

  void _send(Map<String, dynamic> msg) {
    try {
      _channel?.sink.add(jsonEncode(msg));
    } catch (e) {
      debugPrint('ChatWs: send error — $e');
    }
  }

  void _onData(dynamic data) {
    if (_messageCtrl.isClosed) return;
    try {
      final raw = jsonDecode(data as String) as Map<String, dynamic>;
      final type = raw['type'] as String? ?? 'unknown';
      _messageCtrl.add(WsMessage(type: type, raw: raw));
    } catch (e) {
      debugPrint('ChatWs: parse error — $e');
    }
  }

  void _onError(Object error) {
    debugPrint('ChatWs: stream error — $error');
    _setStatus(WsStatus.error);
  }

  void _onDone() {
    debugPrint('ChatWs: connection closed');
    _setStatus(WsStatus.disconnected);
  }

  Future<void> disconnect() async {
    await _sub?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _setStatus(WsStatus.disconnected);
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
    await _channel?.sink.close();
    _channel = null;
    _status = WsStatus.disconnected;
    if (!_messageCtrl.isClosed) await _messageCtrl.close();
    if (!_statusCtrl.isClosed) await _statusCtrl.close();
  }
}
