import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/chat_sessions_cubit.dart';
import '../cubits/chat_sessions_state.dart';
import '../cubits/conversation_cubit.dart';
import '../cubits/conversation_state.dart';
import '../models/chat_models.dart';
import '../../../core/widgets/custom_bottom_nav.dart';
import '../../../core/widgets/scan_menu_overlay.dart';
import '../../recipes/screens/recipes_screen.dart' deferred as recipes_screen;
import '../../meal_plan/screens/meal_plan_screen.dart' deferred as meal_plan_screen;

// ─── FitBite palette ──────────────────────────────────────────────────────────
const _bg = Color(0xFFF5F7F5);
const _white = Colors.white;
const _green = Color(0xFF78B13F);
const _greenLight = Color(0xFFEDF5E1);
const _redLight = Color(0xFFFDE8E8);
const _textPrimary = Color(0xFF1B1B1B);
const _textSecondary = Color(0xFF888888);
const _divider = Color(0xFFE8EDE8);

// ─── Entry-point screen ───────────────────────────────────────────────────────

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with ScanMenuMixin {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _sending = false;
  String? _activeSessionId;

  @override
  void initState() {
    super.initState();
    _textCtrl.addListener(() => setState(() {}));
    _focusNode.addListener(() => setState(() {}));
    context.read<ChatSessionsCubit>().loadSessions();
    context.read<ConversationCubit>().initNew();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    _textCtrl.clear();
    setState(() => _sending = true);
    context.read<ConversationCubit>().sendMessage(text);
    _scrollToBottom();
  }

  void _startNewChat() {
    _scaffoldKey.currentState?.closeDrawer();
    context.read<ConversationCubit>().initNew();
    setState(() {
      _activeSessionId = null;
      _sending = false;
    });
  }

  void _openSession(ChatSession session) {
    _scaffoldKey.currentState?.closeDrawer();
    if (_activeSessionId == session.id) return;
    setState(() {
      _activeSessionId = session.id;
      _sending = false;
    });
    context.read<ConversationCubit>().init(session.id);
  }

  void _deleteSession(ChatSession session) {
    context.read<ChatSessionsCubit>().deleteSession(session.id);
    if (_activeSessionId == session.id) _startNewChat();
  }

  Future<void> _handleNavTap(int index) async {
    if (index == 3) return;
    if (index == 0) {
      Navigator.popUntil(context, (route) => route.isFirst);
      return;
    }
    if (index == 1) {
      await recipes_screen.loadLibrary();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => recipes_screen.RecipesScreen()),
      );
      return;
    }
    if (index == 2) {
      await meal_plan_screen.loadLibrary();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => meal_plan_screen.MealPlanScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _white,
      drawerEnableOpenDragGesture: true,
      drawerEdgeDragWidth: MediaQuery.of(context).size.width * 0.25,
      drawer: _ChatDrawer(
        activeSessionId: _activeSessionId,
        onNewChat: _startNewChat,
        onSelectSession: _openSession,
        onDeleteSession: _deleteSession,
        onRenameSession: (session, title) =>
            context.read<ChatSessionsCubit>().renameSession(session.id, title),
      ),
      appBar: _buildAppBar(),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 3,
        onTap: _handleNavTap,
        onAddTap: toggleScanMenu,
        isMenuOpen: isScanMenuOpen,
      ),
      body: Stack(
        children: [
          BlocListener<ConversationCubit, ConversationState>(
        listenWhen: (prev, curr) =>
            prev is ConversationReady &&
            curr is ConversationReady &&
            prev.sessionId.isEmpty &&
            curr.sessionId.isNotEmpty,
        listener: (context, state) {
          if (state is ConversationReady) {
            setState(() => _activeSessionId = state.sessionId);
            context.read<ChatSessionsCubit>().loadSessions();
          }
        },
        child: Column(
          children: [
            Expanded(
              child: BlocConsumer<ConversationCubit, ConversationState>(
                listener: (context, state) {
                  if (state is ConversationReady) {
                    if (state.live == null) setState(() => _sending = false);
                    _scrollToBottom();
                  }
                },
                builder: (context, state) {
                  if (state is ConversationLoading) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2, color: _green),
                    );
                  }
                  if (state is ConversationError) {
                    return Center(
                      child: Text(state.message, style: const TextStyle(color: Colors.red)),
                    );
                  }
                  if (state is ConversationReady) {
                    return _buildMessageList(state);
                  }
                  return const SizedBox();
                },
              ),
            ),
            _buildInput(),
          ],
        ),
      ),
          Positioned.fill(child: buildScanMenuOverlay()),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: _textPrimary, size: 26),
        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      title: const Text(
        'FitBite AI',
        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w700, fontSize: 17),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_square, color: _green, size: 22),
          tooltip: 'New chat',
          onPressed: _startNewChat,
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _divider),
      ),
    );
  }

  Widget _buildMessageList(ConversationReady state) {
    final hasLive = state.live != null;
    final itemCount = state.history.length + (hasLive ? 1 : 0);

    if (itemCount == 0) return _buildEmpty();

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      itemCount: itemCount,
      itemBuilder: (_, i) {
        if (i < state.history.length) {
          return _MessagePair(
            message: state.history[i],
            onReport: _showReportDialog,
          );
        }
        return _LiveMessagePair(live: state.live!);
      },
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _greenLight,
                shape: BoxShape.circle,
                border: Border.all(color: _green.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: _green, size: 28),
            ),
            const SizedBox(height: 18),
            const Text(
              'How can I help you today?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Ask me anything about nutrition and health',
              style: TextStyle(fontSize: 14, color: _textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            _SuggestionGrid(onTap: (text) {
              _textCtrl.text = text;
              _send();
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildInput() {
    final hasText = _textCtrl.text.trim().isNotEmpty;

    return Container(
      color: _white,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Text field — uses TextField's own OutlineInputBorder, green on focus
            Expanded(
              child: TextField(
                controller: _textCtrl,
                focusNode: _focusNode,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                style: const TextStyle(fontSize: 15, color: _textPrimary),
                decoration: InputDecoration(
                  hintText: 'Ask FitBite AI',
                  hintStyle: const TextStyle(color: _textSecondary),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _green, width: 1.8),
                  ),
                  filled: true,
                  fillColor: _white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Send button — separate green circle
            GestureDetector(
              onTap: (hasText && !_sending) ? _send : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: (hasText && !_sending) ? _green : _greenLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  color: (hasText && !_sending) ? _white : _green,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
    );
  }

  Future<void> _showReportDialog(String interactionId) async {
    String? selectedReason;
    final detailsCtrl = TextEditingController();

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // drag handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // icon
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: _greenLight, shape: BoxShape.circle),
                child: const Icon(Icons.flag_outlined, color: _green, size: 30),
              ),
              const SizedBox(height: 14),
              const Text(
                'Report Response',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _textPrimary),
              ),
              const SizedBox(height: 20),
              // Reason radio list
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reason',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _textSecondary),
                    ),
                    const SizedBox(height: 8),
                    ...reportReasons.map((r) {
                      final selected = selectedReason == r;
                      return InkWell(
                        onTap: () => setSheetState(() => selectedReason = r),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected ? _green : const Color(0xFFCCCCCC),
                                    width: 2,
                                  ),
                                ),
                                child: selected
                                    ? Center(
                                        child: Container(
                                          width: 9,
                                          height: 9,
                                          decoration: const BoxDecoration(
                                            color: _green,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _formatReason(r),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: selected ? _textPrimary : _textSecondary,
                                  fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    // Details field
                    TextField(
                      controller: detailsCtrl,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 14, color: _textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Additional details (optional)',
                        hintStyle: const TextStyle(color: _textSecondary, fontSize: 14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _green, width: 1.5),
                        ),
                        filled: true,
                        fillColor: _bg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetCtx, false),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFDDDDDD)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: selectedReason == null
                            ? null
                            : () => Navigator.pop(sheetCtx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          disabledBackgroundColor: _greenLight,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        child: Text(
                          'Submit',
                          style: TextStyle(
                            color: selectedReason == null ? _green : _white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );

    if (submitted == true && selectedReason != null && mounted) {
      final result = await context.read<ConversationCubit>().reportMessage(
            interactionId,
            selectedReason!,
            details: detailsCtrl.text.trim(),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.success ? 'Report submitted' : (result.error ?? 'Failed')),
            backgroundColor: result.success ? _green : Colors.red,
          ),
        );
      }
    }
  }

  String _formatReason(String r) {
    return r.replaceAll('_', ' ').toLowerCase().split(' ').map((w) {
      return w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}';
    }).join(' ');
  }
}

// ─── Drawer ───────────────────────────────────────────────────────────────────

class _ChatDrawer extends StatelessWidget {
  final String? activeSessionId;
  final VoidCallback onNewChat;
  final ValueChanged<ChatSession> onSelectSession;
  final ValueChanged<ChatSession> onDeleteSession;
  final void Function(ChatSession, String) onRenameSession;

  const _ChatDrawer({
    required this.activeSessionId,
    required this.onNewChat,
    required this.onSelectSession,
    required this.onDeleteSession,
    required this.onRenameSession,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: _white,
      width: MediaQuery.of(context).size.width * 0.82,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _greenLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: _green, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'FitBite AI',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _textPrimary),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Container(height: 1, color: _divider),
            // Session list
            Expanded(
              child: BlocBuilder<ChatSessionsCubit, ChatSessionsState>(
                builder: (context, state) {
                  if (state is ChatSessionsLoading) {
                    return const Center(
                      child: CircularProgressIndicator(strokeWidth: 2, color: _green),
                    );
                  }
                  if (state is ChatSessionsLoaded) {
                    return _SessionList(
                      sessions: state.sessions,
                      activeSessionId: activeSessionId,
                      onSelect: onSelectSession,
                      onRename: onRenameSession,
                      onDelete: onDeleteSession,
                    );
                  }
                  if (state is ChatSessionsError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => context.read<ChatSessionsCubit>().loadSessions(),
                        child: const Text('Retry', style: TextStyle(color: _green)),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
            Container(height: 1, color: _divider),
            // New chat button
            InkWell(
              onTap: onNewChat,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(color: _greenLight, shape: BoxShape.circle),
                      child: const Icon(Icons.edit_outlined, color: _green, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'New Chat',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _green),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Session list ─────────────────────────────────────────────────────────────

class _SessionList extends StatelessWidget {
  final List<ChatSession> sessions;
  final String? activeSessionId;
  final ValueChanged<ChatSession> onSelect;
  final void Function(ChatSession, String) onRename;
  final ValueChanged<ChatSession> onDelete;

  const _SessionList({
    required this.sessions,
    required this.activeSessionId,
    required this.onSelect,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble_outline_rounded, color: _divider, size: 40),
            SizedBox(height: 12),
            Text('No chats yet', style: TextStyle(color: _textSecondary, fontSize: 14)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _green,
      onRefresh: () => context.read<ChatSessionsCubit>().loadSessions(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        itemCount: sessions.length + 1, // +1 for the "Recents" header
        itemBuilder: (_, i) {
          if (i == 0) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(
                'Recents',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            );
          }
          final session = sessions[i - 1];
          return _DrawerSessionTile(
            session: session,
            isActive: session.id == activeSessionId,
            onTap: () => onSelect(session),
            onRename: (title) => onRename(session, title),
            onDelete: () => onDelete(session),
          );
        },
      ),
    );
  }
}

// ─── Session tile ─────────────────────────────────────────────────────────────

class _DrawerSessionTile extends StatelessWidget {
  final ChatSession session;
  final bool isActive;
  final VoidCallback onTap;
  final ValueChanged<String> onRename;
  final VoidCallback onDelete;

  const _DrawerSessionTile({
    required this.session,
    required this.isActive,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  Future<void> _showOptions(BuildContext context) async {
    // Step 1: show rename / delete choice sheet
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFDDDDDD),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // session title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Text(
              session.title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: _textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
          Container(height: 1, color: _divider),
          ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: _greenLight, shape: BoxShape.circle),
              child: const Icon(Icons.edit_outlined, color: _green, size: 20),
            ),
            title: const Text('Rename Chat', style: TextStyle(fontWeight: FontWeight.w500)),
            onTap: () => Navigator.pop(sheetCtx, 'rename'),
          ),
          ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: _redLight, shape: BoxShape.circle),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
            ),
            title: const Text('Delete Chat', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.red)),
            onTap: () => Navigator.pop(sheetCtx, 'delete'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(sheetCtx),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFDDDDDD)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Cancel', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        ],
      ),
    );

    if (choice == null || !context.mounted) return;

    // Step 2: show the specific modal
    if (choice == 'rename') {
      final newTitle = await _showRenameModal(context, session.title);
      if (newTitle != null && newTitle.isNotEmpty) onRename(newTitle);
    } else if (choice == 'delete') {
      if (!context.mounted) return;
      final confirmed = await _showDeleteModal(context, session.title);
      if (confirmed == true) onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: isActive ? _greenLight : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _showOptions(context),
        borderRadius: BorderRadius.circular(10),
        splashColor: _green.withValues(alpha: 0.08),
        highlightColor: _green.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              if (isActive)
                Container(
                  width: 4,
                  height: 16,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Expanded(
                child: Text(
                  session.title,
                  style: TextStyle(
                    fontSize: 14,
                    color: _textPrimary,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Rename modal (screenshot style) ─────────────────────────────────────────

Future<String?> _showRenameModal(BuildContext context, String currentTitle) {
  final ctrl = TextEditingController(text: currentTitle);

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 24),
            decoration: BoxDecoration(color: const Color(0xFFDDDDDD), borderRadius: BorderRadius.circular(2)),
          ),
          // icon
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: _greenLight, shape: BoxShape.circle),
            child: const Icon(Icons.edit_outlined, color: _green, size: 30),
          ),
          const SizedBox(height: 16),
          const Text('Rename Chat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _textPrimary)),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              style: const TextStyle(fontSize: 15, color: _textPrimary),
              decoration: InputDecoration(
                hintText: 'Enter new name',
                hintStyle: const TextStyle(color: _textSecondary),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _divider)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _divider)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _green, width: 2)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFDDDDDD)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: const Text('Cancel', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500, fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(sheetCtx, ctrl.text.trim()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: const Text('Save', style: TextStyle(color: _white, fontWeight: FontWeight.w600, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),
    ),
  );
}

// ─── Delete modal (screenshot style) ─────────────────────────────────────────

Future<bool?> _showDeleteModal(BuildContext context, String sessionTitle) {
  return showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    backgroundColor: _white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // drag handle
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 12, bottom: 24),
          decoration: BoxDecoration(color: const Color(0xFFDDDDDD), borderRadius: BorderRadius.circular(2)),
        ),
        // icon
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(color: _redLight, shape: BoxShape.circle),
          child: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 30),
        ),
        const SizedBox(height: 16),
        const Text('Delete Chat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _textPrimary)),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            '"$sessionTitle"\nwill be permanently deleted.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: _textSecondary, height: 1.6),
          ),
        ),
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(sheetCtx, false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFDDDDDD)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('Cancel', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w500, fontSize: 15)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(sheetCtx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('Delete', style: TextStyle(color: _white, fontWeight: FontWeight.w600, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
      ],
    ),
  );
}

// ─── Message pair (history) ───────────────────────────────────────────────────

class _MessagePair extends StatelessWidget {
  final ChatMessage message;
  final ValueChanged<String> onReport;

  const _MessagePair({required this.message, required this.onReport});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _UserBubble(text: message.userMessage),
        const SizedBox(height: 4),
        _AiBubble(
          text: message.aiResponse,
          isReported: message.isReported,
          onReport: () => onReport(message.id),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ─── Live (streaming) message pair ───────────────────────────────────────────

class _LiveMessagePair extends StatelessWidget {
  final LiveMessage live;

  const _LiveMessagePair({required this.live});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _UserBubble(text: live.userText),
        const SizedBox(height: 4),
        live.isStreaming && live.aiText.isEmpty
            ? const _TypingIndicator()
            : _AiBubble(
                text: live.aiText,
                isStreaming: live.isStreaming,
                isReported: false,
                onReport: null,
              ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ─── User bubble (FitBite green) ─────────────────────────────────────────────

class _UserBubble extends StatelessWidget {
  final String text;

  const _UserBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: _green,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(color: _white, fontSize: 15, height: 1.5),
        ),
      ),
    );
  }
}

// ─── AI message (no bubble, text on background) ──────────────────────────────

class _AiBubble extends StatelessWidget {
  final String text;
  final bool isStreaming;
  final bool isReported;
  final VoidCallback? onReport;

  const _AiBubble({
    required this.text,
    this.isStreaming = false,
    required this.isReported,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 12, top: 2),
            decoration: const BoxDecoration(color: _greenLight, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: _green, size: 14),
          ),
          Expanded(
            child: GestureDetector(
              onLongPress: onReport != null && !isReported ? onReport : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: const TextStyle(fontSize: 15, color: _textPrimary, height: 1.65),
                  ),
                  if (isStreaming) ...[
                    const SizedBox(height: 6),
                    const _BlinkingCursor(),
                  ],
                  if (!isStreaming && onReport != null) ...[
                    const SizedBox(height: 10),
                    if (isReported)
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.flag_rounded, size: 13, color: Colors.orange),
                          SizedBox(width: 4),
                          Text('Reported', style: TextStyle(fontSize: 12, color: Colors.orange)),
                        ],
                      )
                    else
                      GestureDetector(
                        onTap: onReport,
                        child: const Icon(Icons.thumb_down_outlined, size: 16, color: _textSecondary),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Typing indicator ─────────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 12),
            decoration: const BoxDecoration(color: _greenLight, shape: BoxShape.circle),
            child: const Icon(Icons.auto_awesome_rounded, color: _green, size: 14),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              return AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) {
                  final phase = (_ctrl.value - i * 0.18).clamp(0.0, 1.0);
                  final opacity = (1 - (phase - 0.5).abs() * 2).clamp(0.25, 1.0);
                  return Container(
                    width: 7,
                    height: 7,
                    margin: EdgeInsets.only(right: i < 2 ? 5 : 0),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: opacity),
                      shape: BoxShape.circle,
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ─── Blinking cursor ─────────────────────────────────────────────────────────

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor();

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _ctrl,
      child: Container(
        width: 8,
        height: 16,
        decoration: BoxDecoration(color: _green, borderRadius: BorderRadius.circular(2)),
      ),
    );
  }
}

// ─── Suggestion grid (2×2) ────────────────────────────────────────────────────

class _SuggestionGrid extends StatelessWidget {
  final ValueChanged<String> onTap;

  const _SuggestionGrid({required this.onTap});

  static const _suggestions = [
    ('What should I eat for breakfast?', Icons.wb_sunny_outlined),
    ('How much protein do I need daily?', Icons.fitness_center_outlined),
    ('Give me a healthy snack idea', Icons.restaurant_outlined),
    ('How do I lose weight healthily?', Icons.trending_down_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.35,
      ),
      itemCount: _suggestions.length,
      itemBuilder: (_, i) {
        final (text, icon) = _suggestions[i];
        return GestureDetector(
          onTap: () => onTap(text),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _green.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: _green, size: 22),
                const Spacer(),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    color: _textPrimary,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
