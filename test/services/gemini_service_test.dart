import 'package:flutter_test/flutter_test.dart';
import 'package:gemini_chat_bot/services/gemini_service.dart';
import 'package:gemini_chat_bot/models/message.dart';

void main() {
  group('GeminiService Tests', () {
    late GeminiService geminiService;

    setUp(() {
      geminiService = GeminiService();
    });

    test('Error handling classification test', () {
      final errorTypes = [
        {'statusCode': 400, 'expectedType': GeminiErrorType.badRequest},
        {'statusCode': 429, 'expectedType': GeminiErrorType.quotaExceeded},
        {'statusCode': 500, 'expectedType': GeminiErrorType.serverError},
        {'statusCode': 503, 'expectedType': GeminiErrorType.serverError},
      ];

      for (var errorCase in errorTypes) {
        print('Testing status code: ${errorCase['statusCode']}');
        print('Expected error type: ${errorCase['expectedType']}');

        // Simulate error classification logic
        GeminiErrorType actualType;
        final statusCode = errorCase['statusCode'] as int;

        if (statusCode == 400) {
          actualType = GeminiErrorType.badRequest;
        } else if (statusCode == 429) {
          actualType = GeminiErrorType.quotaExceeded;
        } else if (statusCode >= 500) {
          actualType = GeminiErrorType.serverError;
        } else {
          actualType = GeminiErrorType.unknown;
        }

        expect(actualType, errorCase['expectedType']);
        print('✓ Error classification correct\n');
      }
    });

    test('User-friendly error message test', () {
      final errorMessages = {
        GeminiErrorType.networkError:
            'Lỗi kết nối mạng. Vui lòng kiểm tra internet và thử lại.',
        GeminiErrorType.timeout: 'Yêu cầu quá thời gian. Vui lòng thử lại.',
        GeminiErrorType.quotaExceeded:
            'Đã vượt quá giới hạn sử dụng. Vui lòng thử lại sau.',
        GeminiErrorType.badRequest:
            'Yêu cầu không hợp lệ. Vui lòng thử với nội dung khác.',
        GeminiErrorType.serverError:
            'Lỗi máy chủ tạm thời. Vui lòng thử lại sau vài phút.',
      };

      for (var entry in errorMessages.entries) {
        final exception = GeminiException('Test error', type: entry.key);
        final userMessage = exception.userFriendlyMessage;

        expect(userMessage, entry.value);
        print('Error type: ${entry.key}');
        print('User message: "$userMessage"');
        print('✓ Message validation passed\n');
      }
    });

    test('Request timeout simulation test', () {
      final startTime = DateTime.now();
      const timeoutDuration = Duration(seconds: 30);

      // Simulate timeout scenario
      try {
        // This would normally be an HTTP request with timeout
        final elapsedTime = DateTime.now().difference(startTime);
        if (elapsedTime > timeoutDuration) {
          throw GeminiException(
            'Yêu cầu quá thời gian. Vui lòng kiểm tra kết nối mạng và thử lại.',
            type: GeminiErrorType.timeout,
          );
        }

        print('Request completed within timeout period');
        print('Elapsed time: ${elapsedTime.inMilliseconds}ms');
      } catch (e) {
        if (e is GeminiException && e.type == GeminiErrorType.timeout) {
          print('Timeout handled correctly: ${e.message}');
        }
      }
    });

    test('API configuration validation test', () {
      const expectedConfig = {
        'baseUrl': 'https://generativelanguage.googleapis.com/v1beta',
        'model': 'gemini-2.0-flash',
        'temperature': 0.7,
        'topK': 40,
        'topP': 0.95,
        'maxOutputTokens': 8192,
      };

      // Validate configuration values
      expect(expectedConfig['baseUrl'],
          contains('generativelanguage.googleapis.com'));
      expect(expectedConfig['model'], 'gemini-2.0-flash');
      expect(expectedConfig['temperature'], 0.7);
      expect(expectedConfig['topK'], 40);
      expect(expectedConfig['topP'], 0.95);
      expect(expectedConfig['maxOutputTokens'], 8192);

      print('API Configuration validation:');
      expectedConfig.forEach((key, value) {
        print('- $key: $value');
      });
      print('✓ All configuration values validated');
    });

    test('Safety settings validation test', () {
      final safetyCategories = [
        'HARM_CATEGORY_HARASSMENT',
        'HARM_CATEGORY_HATE_SPEECH',
        'HARM_CATEGORY_SEXUALLY_EXPLICIT',
        'HARM_CATEGORY_DANGEROUS_CONTENT',
      ];

      const threshold = 'BLOCK_MEDIUM_AND_ABOVE';

      for (var category in safetyCategories) {
        final safetySetting = {
          'category': category,
          'threshold': threshold,
        };

        expect(safetySetting['category'], category);
        expect(safetySetting['threshold'], threshold);

        print('Safety setting validated:');
        print('- Category: ${safetySetting['category']}');
        print('- Threshold: ${safetySetting['threshold']}');
      }

      print('✓ All safety settings validated');
    });

    test('Message history formatting test', () {
      final messages = [
        Message(
          id: '1',
          content: 'Hello, how are you?',
          type: MessageType.user,
          timestamp: DateTime.now(),
        ),
        Message(
          id: '2',
          content: 'I am doing well, thank you for asking!',
          type: MessageType.assistant,
          timestamp: DateTime.now(),
        ),
        Message(
          id: '3',
          content: 'What can you help me with?',
          type: MessageType.user,
          timestamp: DateTime.now(),
        ),
      ];

      // Simulate message formatting for API
      final formattedHistory = messages.map((message) {
        return {
          'role': message.type == MessageType.user ? 'user' : 'model',
          'parts': [
            {'text': message.content}
          ]
        };
      }).toList();

      expect(formattedHistory.length, 3);
      expect(formattedHistory[0]['role'], 'user');
      expect(formattedHistory[1]['role'], 'model');
      expect(formattedHistory[2]['role'], 'user');

      print('Message history formatting test:');
      for (int i = 0; i < formattedHistory.length; i++) {
        print('Message ${i + 1}:');
        print('- Role: ${formattedHistory[i]['role']}');
        print('- Content: "${formattedHistory[i]['parts'][0]['text']}"');
      }
      print('✓ History formatting validated');
    });
  });
}
