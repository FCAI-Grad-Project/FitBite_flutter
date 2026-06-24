import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/chat_models.dart';
import '../services/chat_service.dart';
import '../services/chat_ws_service.dart';
import 'conversation_state.dart';

class ConversationCubit extends Cubit<ConversationState> {
  final ChatService _service;
  final ChatWsService _ws;
  StreamSubscription? _wsSub;
  StreamSubscription? _statusSub;
  Timer? _responseTimeout;

  ConversationCubit({ChatService? service, ChatWsService? ws})
      : _service = service ?? ChatService(),
        _ws = ws ?? ChatWsService(),
        super(const ConversationInitial());

  ConversationReady get _ready => state as ConversationReady;
  bool get _isReady => state is ConversationReady;

  /// Start a blank new chat — session is NOT created in DB until first message.
  Future<void> initNew() async {
    if (_isReady) await _disconnectWs();
    emit(const ConversationReady(history: [], sessionId: ''));
  }

  /// Load an existing session from the DB and connect WebSocket.
  Future<void> init(String sessionId) async {
    if (_isReady && _ready.sessionId == sessionId) return;
    if (_isReady) await _disconnectWs();
    emit(const ConversationLoading());
    try {
      final history = await _service.getMessages(sessionId);
      emit(ConversationReady(history: history, sessionId: sessionId));
      await _connectWs();
    } catch (e) {
      emit(ConversationError(e.toString()));
    }
  }

  Future<void> _connectWs() async {
    _statusSub = _ws.status.listen((s) {
      if (!_isReady) return;
      emit(_ready.copyWith(wsConnected: s == WsStatus.connected));
    });
    _wsSub = _ws.messages.listen(_handleWsMessage);
    await _ws.connect();
  }

  Future<void> _disconnectWs() async {
    _cancelResponseTimeout();
    await _wsSub?.cancel();
    _wsSub = null;
    await _statusSub?.cancel();
    _statusSub = null;
    await _ws.disconnect();
  }

  void _handleWsMessage(WsMessage msg) {
    if (!_isReady) return;

    switch (msg.type) {
      case 'chunk':
      case 'stream':
        _cancelResponseTimeout();
        final live = _ready.live;
        if (live != null) {
          live.aiText += msg.content ?? '';
          live.interactionId ??= msg.interactionId;
          live.sessionId ??= msg.sessionId;
          emit(_ready.copyWith(live: live));
        }

      case 'done':
      case 'stream_end':
      case 'message':
        _cancelResponseTimeout();
        final live = _ready.live;
        if (live != null) {
          final content = msg.type == 'message' ? (msg.content ?? '') : live.aiText;
          final finishedMsg = ChatMessage(
            id: msg.interactionId ?? live.interactionId ?? '',
            userMessage: live.userText,
            aiResponse: content,
            isReported: false,
            createdAt: DateTime.now(),
            mealId: null,
          );
          emit(_ready.copyWith(
            history: [..._ready.history, finishedMsg],
            clearLive: true,
          ));
        }

      case 'error':
        _cancelResponseTimeout();
        if (_ready.live != null) {
          final live = _ready.live!;
          live.isStreaming = false;
          live.aiText = 'Error: ${msg.message ?? 'Something went wrong'}';
          emit(_ready.copyWith(live: live));
        }
    }
  }

  /// Send a message. On the first message of a new chat, creates the DB session
  /// automatically using the message text as the title. Does nothing if not ready.
  Future<void> sendMessage(String content, {String? mealId}) async {
    if (!_isReady) return;

    String sessionId = _ready.sessionId;

    // Lazy session creation: only hit the DB when the user actually sends.
    if (sessionId.isEmpty) {
      final title = content.length > 60 ? '${content.substring(0, 60)}...' : content;
      final session = await _service.createSession(title);
      if (session == null || isClosed) return;
      sessionId = session.id;
      emit(_ready.copyWith(sessionId: sessionId));
      await _connectWs();
    }

    final live = LiveMessage(userText: content);
    emit(_ready.copyWith(live: live));
    _ws.sendChat(content, sessionId: sessionId, mealId: mealId);
    _startResponseTimeout();
  }

  void _startResponseTimeout() {
    _responseTimeout?.cancel();
    _responseTimeout = Timer(const Duration(seconds: 30), () {
      if (!_isReady || _ready.live == null) return;
      final live = _ready.live!;
      live.isStreaming = false;
      if (live.aiText.isEmpty) {
        live.aiText = 'No response received. Please try again.';
      }
      emit(_ready.copyWith(live: live));
    });
  }

  void _cancelResponseTimeout() {
    _responseTimeout?.cancel();
    _responseTimeout = null;
  }

  Future<({bool success, String? error})> reportMessage(
    String interactionId,
    String reason, {
    String? details,
  }) async {
    final result = await _service.reportInteraction(interactionId, reason, details: details);
    if (result.success && _isReady) {
      final updated = _ready.history
          .map((m) => m.id == interactionId ? m.copyWith(isReported: true, reportReason: reason) : m)
          .toList();
      emit(_ready.copyWith(history: updated));
    }
    return result;
  }

  @override
  Future<void> close() async {
    _cancelResponseTimeout();
    await _wsSub?.cancel();
    await _statusSub?.cancel();
    await _ws.dispose();
    return super.close();
  }
}
