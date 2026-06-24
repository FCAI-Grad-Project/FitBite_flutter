import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/chat_sessions_cubit.dart';
import '../cubits/chat_sessions_state.dart';
import '../cubits/conversation_cubit.dart';
import '../models/chat_models.dart';
import 'chat_conversation_screen.dart';

class ChatSessionsScreen extends StatefulWidget {
  const ChatSessionsScreen({super.key});

  @override
  State<ChatSessionsScreen> createState() => _ChatSessionsScreenState();
}

class _ChatSessionsScreenState extends State<ChatSessionsScreen> {
  static const _bg = Color(0xFF171717);
  static const _surface = Color(0xFF2F2F2F);
  static const _textPrimary = Color(0xFFECECEC);
  static const _textSecondary = Color(0xFF8E8EA0);
  static const _green = Color(0xFF78B13F);

  @override
  void initState() {
    super.initState();
    context.read<ChatSessionsCubit>().loadSessions();
  }

  Future<void> _newChat() async {
    final cubit = context.read<ChatSessionsCubit>();
    final title = await _showTitleDialog(context, initial: '', hint: 'Chat title (optional)');
    if (title == null) return;

    final session = await cubit.createSession(title.isEmpty ? 'New Chat' : title);
    if (session != null && mounted) _openSession(session);
  }

  void _openSession(ChatSession session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => ConversationCubit()..init(session.id),
          child: ChatConversationScreen(session: session),
        ),
      ),
    ).then((_) {
      if (mounted) context.read<ChatSessionsCubit>().loadSessions();
    });
  }

  Future<void> _rename(ChatSession session) async {
    final title = await _showTitleDialog(context, initial: session.title);
    if (title != null && title.isNotEmpty && mounted) {
      context.read<ChatSessionsCubit>().renameSession(session.id, title);
    }
  }

  Future<void> _delete(ChatSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete chat?', style: TextStyle(color: _textPrimary)),
        content: Text(
          'This will permanently delete "${session.title}".',
          style: const TextStyle(color: _textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: _textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<ChatSessionsCubit>().deleteSession(session.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'FitBite AI',
          style: TextStyle(
            color: _textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: _textPrimary, size: 22),
            tooltip: 'New chat',
            onPressed: _newChat,
          ),
        ],
      ),
      body: BlocBuilder<ChatSessionsCubit, ChatSessionsState>(
        builder: (context, state) {
          if (state is ChatSessionsLoading) {
            return const Center(child: CircularProgressIndicator(color: Colors.white38));
          }
          if (state is ChatSessionsError) {
            return _errorView(state.message);
          }
          if (state is ChatSessionsLoaded) {
            if (state.sessions.isEmpty) return _emptyView();
            return _sessionList(state.sessions);
          }
          return const SizedBox();
        },
      ),
    );
  }

  Widget _sessionList(List<ChatSession> sessions) {
    final grouped = _groupByDate(sessions);

    return RefreshIndicator(
      color: Colors.white,
      backgroundColor: _surface,
      onRefresh: () => context.read<ChatSessionsCubit>().loadSessions(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 40),
        itemCount: grouped.length,
        itemBuilder: (_, i) {
          final item = grouped[i];
          if (item is String) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(
                item,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _textSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            );
          }
          final session = item as ChatSession;
          return _SessionTile(
            session: session,
            onTap: () => _openSession(session),
            onRename: () => _rename(session),
            onDelete: () => _delete(session),
          );
        },
      ),
    );
  }

  /// Returns a flat list alternating String labels and ChatSession items.
  List<Object> _groupByDate(List<ChatSession> sessions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final thirtyDaysAgo = today.subtract(const Duration(days: 30));

    final groups = <String, List<ChatSession>>{
      'Today': [],
      'Yesterday': [],
      'Previous 7 Days': [],
      'Previous 30 Days': [],
      'Older': [],
    };

    for (final s in sessions) {
      final d = DateTime(s.updatedAt.year, s.updatedAt.month, s.updatedAt.day);
      if (!d.isBefore(today)) {
        groups['Today']!.add(s);
      } else if (!d.isBefore(yesterday)) {
        groups['Yesterday']!.add(s);
      } else if (d.isAfter(sevenDaysAgo)) {
        groups['Previous 7 Days']!.add(s);
      } else if (d.isAfter(thirtyDaysAgo)) {
        groups['Previous 30 Days']!.add(s);
      } else {
        groups['Older']!.add(s);
      }
    }

    final result = <Object>[];
    for (final label in groups.keys) {
      final items = groups[label]!;
      if (items.isEmpty) continue;
      result.add(label);
      result.addAll(items);
    }
    return result;
  }

  Widget _emptyView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _surface,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded, color: _textPrimary, size: 30),
          ),
          const SizedBox(height: 16),
          const Text(
            'No conversations yet',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: _textPrimary),
          ),
          const SizedBox(height: 8),
          const Text(
            'Start a new chat with your AI\nnutrition assistant',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: _textSecondary, height: 1.5),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: _newChat,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'New chat',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView(String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 44),
          const SizedBox(height: 12),
          Text(msg, style: const TextStyle(color: _textSecondary)),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.read<ChatSessionsCubit>().loadSessions(),
            child: const Text('Retry', style: TextStyle(color: _textPrimary)),
          ),
        ],
      ),
    );
  }
}

// ── Session tile ──────────────────────────────────────────────────────────────

class _SessionTile extends StatelessWidget {
  final ChatSession session;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _SessionTile({
    required this.session,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      splashColor: Colors.white10,
      highlightColor: Colors.white10,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  session.title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFFECECEC),
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF8E8EA0), size: 20),
                color: const Color(0xFF3A3A3A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (v) {
                  if (v == 'rename') onRename();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: const [
                        Icon(Icons.edit_outlined, size: 17, color: Color(0xFFECECEC)),
                        SizedBox(width: 10),
                        Text('Rename', style: TextStyle(color: Color(0xFFECECEC), fontSize: 14)),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: const [
                        Icon(Icons.delete_outline_rounded, size: 17, color: Colors.redAccent),
                        SizedBox(width: 10),
                        Text('Delete', style: TextStyle(color: Colors.redAccent, fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Title dialog ──────────────────────────────────────────────────────────────

Future<String?> _showTitleDialog(
  BuildContext context, {
  required String initial,
  String hint = 'Chat title',
}) async {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF2F2F2F),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Chat title', style: TextStyle(color: Color(0xFFECECEC))),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        style: const TextStyle(color: Color(0xFFECECEC)),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF8E8EA0)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.white54),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Color(0xFF8E8EA0))),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, ctrl.text.trim()),
          child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );
}
