class ChatSession {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int messageCount;

  const ChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messageCount,
  });

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      messageCount: (json['_count'] as Map<String, dynamic>?)?['interactions'] as int? ?? 0,
    );
  }

  ChatSession copyWith({String? title}) {
    return ChatSession(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      updatedAt: updatedAt,
      messageCount: messageCount,
    );
  }
}

class ChatMessage {
  final String id;
  final String userMessage;
  final String aiResponse;
  final String? mealId;
  final bool isReported;
  final String? reportReason;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.userMessage,
    required this.aiResponse,
    this.mealId,
    required this.isReported,
    this.reportReason,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      userMessage: json['user_message'] as String? ?? '',
      aiResponse: json['ai_response'] as String? ?? '',
      mealId: json['meal_id'] as String?,
      isReported: json['is_reported'] as bool? ?? false,
      reportReason: json['report_reason'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  ChatMessage copyWith({bool? isReported, String? reportReason}) {
    return ChatMessage(
      id: id,
      userMessage: userMessage,
      aiResponse: aiResponse,
      mealId: mealId,
      isReported: isReported ?? this.isReported,
      reportReason: reportReason ?? this.reportReason,
      createdAt: createdAt,
    );
  }
}

// Represents a message pair being built in real-time via WebSocket
class LiveMessage {
  final String userText;
  String aiText;
  bool isStreaming;
  String? interactionId;
  String? sessionId;

  LiveMessage({
    required this.userText,
    this.aiText = '',
    this.isStreaming = true,
    this.interactionId,
    this.sessionId,
  });
}

const reportReasons = [
  'WRONG_INFORMATION',
  'HARMFUL_CONTENT',
  'IRRELEVANT_RESPONSE',
  'OTHER',
];
