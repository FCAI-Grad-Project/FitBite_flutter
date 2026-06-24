import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/conversation_cubit.dart';
import '../cubits/conversation_state.dart';
import '../models/chat_models.dart';

class ChatConversationScreen extends StatefulWidget {
  final ChatSession session;

  const ChatConversationScreen({super.key, required this.session});

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  static const _bg = Color(0xFF212121);
  static const _surface = Color(0xFF2F2F2F);
  static const _textPrimary = Color(0xFFECECEC);
  static const _textSecondary = Color(0xFF8E8EA0);

  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _textCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: Column(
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
                  return const Center(child: CircularProgressIndicator(color: Colors.white38));
                }
                if (state is ConversationError) {
                  return Center(
                    child: Text(state.message, style: const TextStyle(color: Colors.redAccent)),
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
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bg,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textPrimary, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        widget.session.title,
        style: const TextStyle(
          color: _textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildMessageList(ConversationReady state) {
    final hasLive = state.live != null;
    final itemCount = state.history.length + (hasLive ? 1 : 0);

    if (itemCount == 0) return _emptyConversation();

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      itemCount: itemCount,
      itemBuilder: (_, i) {
        if (i < state.history.length) {
          return _MessagePair(
            message: state.history[i],
            onReport: (id) => _showReportDialog(id),
          );
        }
        return _LiveMessagePair(live: state.live!);
      },
    );
  }

  Widget _emptyConversation() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white12),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: _textPrimary, size: 28),
            ),
            const SizedBox(height: 20),
            const Text(
              'How can I help you today?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _textPrimary,
              ),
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
      color: _bg,
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 14,
      ),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: const BoxConstraints(maxHeight: 160),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  style: const TextStyle(fontSize: 15, color: _textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Message FitBite AI',
                    hintStyle: TextStyle(color: _textSecondary),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: GestureDetector(
                  onTap: (hasText && !_sending) ? _send : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: (hasText && !_sending) ? Colors.white : const Color(0xFF4A4A4A),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_upward_rounded,
                      color: (hasText && !_sending) ? Colors.black : const Color(0xFF676767),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showReportDialog(String interactionId) async {
    String? selectedReason;
    final detailsCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Report response', style: TextStyle(color: _textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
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
                  onTap: () => setDlgState(() => selectedReason = r),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? Colors.white : Colors.white38,
                              width: 2,
                            ),
                          ),
                          child: selected
                              ? Center(
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Text(_formatReason(r), style: const TextStyle(fontSize: 13, color: _textPrimary)),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 10),
              TextField(
                controller: detailsCtrl,
                maxLines: 2,
                style: const TextStyle(color: _textPrimary),
                decoration: InputDecoration(
                  hintText: 'Additional details (optional)',
                  hintStyle: const TextStyle(color: _textSecondary),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.white24),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Colors.white54),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: _textSecondary)),
            ),
            TextButton(
              onPressed: selectedReason == null ? null : () => Navigator.pop(ctx, true),
              child: const Text('Submit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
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
            backgroundColor: result.success ? const Color(0xFF78B13F) : Colors.red,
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

// ── Message pair (history) ────────────────────────────────────────────────────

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

// ── Live (streaming) message pair ─────────────────────────────────────────────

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

// ── User bubble ───────────────────────────────────────────────────────────────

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
        decoration: BoxDecoration(
          color: const Color(0xFF2F2F2F),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          style: const TextStyle(color: Color(0xFFECECEC), fontSize: 15, height: 1.5),
        ),
      ),
    );
  }
}

// ── AI message (no bubble) ────────────────────────────────────────────────────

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
            decoration: BoxDecoration(
              color: const Color(0xFF2F2F2F),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFECECEC), size: 13),
          ),
          Expanded(
            child: GestureDetector(
              onLongPress: onReport != null && !isReported ? onReport : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFFECECEC),
                      height: 1.65,
                    ),
                  ),
                  if (isStreaming) ...[
                    const SizedBox(height: 6),
                    const _BlinkingCursor(),
                  ],
                  if (!isStreaming && onReport != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (isReported)
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.flag_rounded, size: 13, color: Colors.orange),
                              SizedBox(width: 4),
                              Text(
                                'Reported',
                                style: TextStyle(fontSize: 12, color: Colors.orange),
                              ),
                            ],
                          )
                        else
                          GestureDetector(
                            onTap: onReport,
                            child: const Icon(
                              Icons.thumb_down_outlined,
                              size: 16,
                              color: Color(0xFF8E8EA0),
                            ),
                          ),
                      ],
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

// ── Typing indicator ──────────────────────────────────────────────────────────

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
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2F2F2F),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFECECEC), size: 13),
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
                      color: Color.fromRGBO(236, 236, 236, opacity),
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

// ── Blinking cursor for streaming ─────────────────────────────────────────────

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
        decoration: BoxDecoration(
          color: const Color(0xFFECECEC),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

// ── Suggestion grid (2×2 cards) ───────────────────────────────────────────────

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
              color: const Color(0xFF2F2F2F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: const Color(0xFF8E8EA0), size: 20),
                const Spacer(),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFECECEC),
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
