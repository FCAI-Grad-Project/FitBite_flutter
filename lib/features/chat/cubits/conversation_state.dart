import 'package:equatable/equatable.dart';
import '../models/chat_models.dart';

abstract class ConversationState extends Equatable {
  const ConversationState();
  @override
  List<Object?> get props => [];
}

class ConversationInitial extends ConversationState {
  const ConversationInitial();
}

class ConversationLoading extends ConversationState {
  const ConversationLoading();
}

class ConversationReady extends ConversationState {
  final List<ChatMessage> history;
  final LiveMessage? live; // message pair currently being streamed
  final bool wsConnected;
  final String sessionId;

  const ConversationReady({
    required this.history,
    required this.sessionId,
    this.live,
    this.wsConnected = false,
  });

  ConversationReady copyWith({
    List<ChatMessage>? history,
    LiveMessage? live,
    bool? wsConnected,
    String? sessionId,
    bool clearLive = false,
  }) {
    return ConversationReady(
      history: history ?? this.history,
      sessionId: sessionId ?? this.sessionId,
      live: clearLive ? null : (live ?? this.live),
      wsConnected: wsConnected ?? this.wsConnected,
    );
  }

  @override
  List<Object?> get props => [history, live, wsConnected, sessionId];
}

class ConversationError extends ConversationState {
  final String message;
  const ConversationError(this.message);
  @override
  List<Object?> get props => [message];
}
