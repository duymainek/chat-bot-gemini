import 'package:json_annotation/json_annotation.dart';
import 'message.dart';

part 'conversation.g.dart';

@JsonSerializable()
class Conversation {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Message> messages;
  final Map<String, Map<String, dynamic>>? messageTokenUsage;

  const Conversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
    this.messageTokenUsage,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) =>
      _$ConversationFromJson(json);

  Map<String, dynamic> toJson() => _$ConversationToJson(this);

  /// Create a new conversation
  factory Conversation.create({
    String? firstMessage,
  }) {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();

    return Conversation(
      id: id,
      title: _generateTitle(firstMessage),
      createdAt: now,
      updatedAt: now,
      messages: [],
      messageTokenUsage: {},
    );
  }

  /// Generate a title from the first message or use default
  static String _generateTitle(String? firstMessage) {
    if (firstMessage == null || firstMessage.trim().isEmpty) {
      return 'New Chat';
    }

    final title = firstMessage.trim();
    return title.length > 30 ? '${title.substring(0, 30)}...' : title;
  }

  /// Copy with updates
  Conversation copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Message>? messages,
    Map<String, Map<String, dynamic>>? messageTokenUsage,
  }) {
    return Conversation(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
      messageTokenUsage: messageTokenUsage ?? this.messageTokenUsage,
    );
  }

  /// Add a message to the conversation
  Conversation addMessage(Message message, {Map<String, dynamic>? tokenUsage}) {
    final updatedMessages = List<Message>.from(messages)..add(message);
    final updatedTokenUsage = messageTokenUsage != null
        ? Map<String, Map<String, dynamic>>.from(messageTokenUsage!)
        : <String, Map<String, dynamic>>{};

    if (tokenUsage != null) {
      updatedTokenUsage[message.id] = tokenUsage;
    }

    return copyWith(
      messages: updatedMessages,
      messageTokenUsage: updatedTokenUsage,
      updatedAt: DateTime.now(),
    );
  }

  /// Get a preview of the last message
  String get preview {
    if (messages.isEmpty) return 'No messages';

    final lastMessage = messages.last;
    final content = lastMessage.content.trim();
    return content.length > 50 ? '${content.substring(0, 50)}...' : content;
  }

  /// Get formatted time for display
  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(updatedAt);

    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  /// Check if conversation is empty
  bool get isEmpty => messages.isEmpty;

  /// Get user messages count
  int get userMessagesCount => messages.where((msg) => msg.isUser).length;

  /// Get assistant messages count
  int get assistantMessagesCount =>
      messages.where((msg) => msg.type == MessageType.assistant).length;
}
