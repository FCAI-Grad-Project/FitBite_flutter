import 'package:equatable/equatable.dart';
import '../models/chat_models.dart';

abstract class ChatSessionsState extends Equatable {
  const ChatSessionsState();
  @override
  List<Object?> get props => [];
}

class ChatSessionsInitial extends ChatSessionsState {
  const ChatSessionsInitial();
}

class ChatSessionsLoading extends ChatSessionsState {
  const ChatSessionsLoading();
}

class ChatSessionsLoaded extends ChatSessionsState {
  final List<ChatSession> sessions;
  const ChatSessionsLoaded(this.sessions);
  @override
  List<Object?> get props => [sessions];
}

class ChatSessionsError extends ChatSessionsState {
  final String message;
  const ChatSessionsError(this.message);
  @override
  List<Object?> get props => [message];
}
