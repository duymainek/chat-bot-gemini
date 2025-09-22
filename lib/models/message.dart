import 'package:json_annotation/json_annotation.dart';

part 'message.g.dart';

enum MessageType { user, assistant, system }

@JsonSerializable()
class Message {
  final String id;
  final String content;
  final MessageType type;
  final DateTime timestamp;
  final bool isLoading;
  final bool isStreaming;
  final String? error;

  const Message({
    required this.id,
    required this.content,
    required this.type,
    required this.timestamp,
    this.isLoading = false,
    this.isStreaming = false,
    this.error,
  });

  factory Message.fromJson(Map<String, dynamic> json) =>
      _$MessageFromJson(json);
  Map<String, dynamic> toJson() => _$MessageToJson(this);

  Message copyWith({
    String? id,
    String? content,
    MessageType? type,
    DateTime? timestamp,
    bool? isLoading,
    bool? isStreaming,
    String? error,
  }) {
    return Message(
      id: id ?? this.id,
      content: content ?? this.content,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isLoading: isLoading ?? this.isLoading,
      isStreaming: isStreaming ?? this.isStreaming,
      error: error ?? this.error,
    );
  }

  bool get isUser => type == MessageType.user;
  bool get isAssistant => type == MessageType.assistant;
  bool get hasError => error != null;
}
