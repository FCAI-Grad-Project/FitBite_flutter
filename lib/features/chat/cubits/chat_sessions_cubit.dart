import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/chat_models.dart';
import '../services/chat_service.dart';
import 'chat_sessions_state.dart';

class ChatSessionsCubit extends Cubit<ChatSessionsState> {
  final ChatService _service;

  ChatSessionsCubit({ChatService? service})
      : _service = service ?? ChatService(),
        super(const ChatSessionsInitial());

  List<ChatSession> get _current =>
      state is ChatSessionsLoaded ? (state as ChatSessionsLoaded).sessions : [];

  Future<void> loadSessions() async {
    emit(const ChatSessionsLoading());
    try {
      final sessions = await _service.listSessions();
      emit(ChatSessionsLoaded(sessions));
    } catch (e) {
      emit(ChatSessionsError(e.toString()));
    }
  }

  Future<ChatSession?> createSession(String title) async {
    final session = await _service.createSession(title);
    if (session != null) {
      emit(ChatSessionsLoaded([session, ..._current]));
    }
    return session;
  }

  Future<void> renameSession(String id, String title) async {
    final ok = await _service.renameSession(id, title);
    if (ok) {
      final updated = _current.map((s) => s.id == id ? s.copyWith(title: title) : s).toList();
      emit(ChatSessionsLoaded(updated));
    }
  }

  Future<void> deleteSession(String id) async {
    final ok = await _service.deleteSession(id);
    if (ok) {
      emit(ChatSessionsLoaded(_current.where((s) => s.id != id).toList()));
    }
  }
}
