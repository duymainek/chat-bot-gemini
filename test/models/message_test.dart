import 'package:flutter_test/flutter_test.dart';
import 'package:gemini_chat_bot/models/message.dart';
import 'dart:convert';

void main() {
  group('Message Model Tests', () {
    test('Message creation and properties test', () {
      final message = Message(
        id: 'test_id_123',
        content: 'Test message content',
        type: MessageType.user,
        timestamp: DateTime(2024, 1, 15, 10, 30),
      );

      expect(message.id, 'test_id_123');
      expect(message.content, 'Test message content');
      expect(message.type, MessageType.user);
      expect(message.isUser, true);
      expect(message.isAssistant, false);
      expect(message.isLoading, false);
      expect(message.hasError, false);

      print('Message created successfully with properties:');
      print('- ID: ${message.id}');
      print('- Content: ${message.content}');
      print('- Type: ${message.type}');
      print('- Is User: ${message.isUser}');
    });

    test('Message JSON serialization test', () {
      final originalMessage = Message(
        id: 'json_test_123',
        content: 'JSON serialization test message',
        type: MessageType.assistant,
        timestamp: DateTime(2024, 1, 15, 14, 45),
        isLoading: false,
        error: null,
      );

      // Serialize to JSON
      final jsonMap = originalMessage.toJson();
      final jsonString = jsonEncode(jsonMap);

      print('Serialized JSON: $jsonString');

      // Deserialize from JSON
      final deserializedMap = jsonDecode(jsonString) as Map<String, dynamic>;
      final deserializedMessage = Message.fromJson(deserializedMap);

      // Verify all properties match
      expect(deserializedMessage.id, originalMessage.id);
      expect(deserializedMessage.content, originalMessage.content);
      expect(deserializedMessage.type, originalMessage.type);
      expect(deserializedMessage.timestamp, originalMessage.timestamp);
      expect(deserializedMessage.isLoading, originalMessage.isLoading);
      expect(deserializedMessage.error, originalMessage.error);

      print('JSON serialization/deserialization successful');
    });

    test('Message copyWith functionality test', () {
      final originalMessage = Message(
        id: 'original_123',
        content: 'Original content',
        type: MessageType.user,
        timestamp: DateTime(2024, 1, 15, 16, 20),
      );

      final updatedMessage = originalMessage.copyWith(
        content: 'Updated content',
        isLoading: true,
      );

      expect(updatedMessage.id, 'original_123'); // Unchanged
      expect(updatedMessage.content, 'Updated content'); // Changed
      expect(updatedMessage.type, MessageType.user); // Unchanged
      expect(updatedMessage.isLoading, true); // Changed

      print('CopyWith test successful:');
      print('- Original content: "${originalMessage.content}"');
      print('- Updated content: "${updatedMessage.content}"');
      print(
          '- Loading state changed: ${originalMessage.isLoading} -> ${updatedMessage.isLoading}');
    });

    test('Message type validation test', () {
      final userMessage = Message(
        id: 'user_msg',
        content: 'User message',
        type: MessageType.user,
        timestamp: DateTime.now(),
      );

      final assistantMessage = Message(
        id: 'assistant_msg',
        content: 'Assistant response',
        type: MessageType.assistant,
        timestamp: DateTime.now(),
      );

      final systemMessage = Message(
        id: 'system_msg',
        content: 'System message',
        type: MessageType.system,
        timestamp: DateTime.now(),
      );

      expect(userMessage.isUser, true);
      expect(userMessage.isAssistant, false);

      expect(assistantMessage.isUser, false);
      expect(assistantMessage.isAssistant, true);

      expect(systemMessage.isUser, false);
      expect(systemMessage.isAssistant, false);

      print('Message type validation completed:');
      print('- User message isUser: ${userMessage.isUser}');
      print('- Assistant message isAssistant: ${assistantMessage.isAssistant}');
      print('- System message properties validated');
    });

    test('Error handling in messages test', () {
      final errorMessage = Message(
        id: 'error_msg',
        content: 'Failed message',
        type: MessageType.assistant,
        timestamp: DateTime.now(),
        error: 'Network error occurred',
      );

      expect(errorMessage.hasError, true);
      expect(errorMessage.error, 'Network error occurred');

      final normalMessage = Message(
        id: 'normal_msg',
        content: 'Normal message',
        type: MessageType.user,
        timestamp: DateTime.now(),
      );

      expect(normalMessage.hasError, false);
      expect(normalMessage.error, null);

      print('Error handling test results:');
      print('- Error message hasError: ${errorMessage.hasError}');
      print('- Error message error: "${errorMessage.error}"');
      print('- Normal message hasError: ${normalMessage.hasError}');
    });
  });
}
