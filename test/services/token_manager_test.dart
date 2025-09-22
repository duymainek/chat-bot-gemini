import 'package:flutter_test/flutter_test.dart';
import 'package:gemini_chat_bot/models/message.dart';
import 'package:gemini_chat_bot/services/token_manager.dart';

void main() {
  group('TokenManager Tests', () {
    test('Token estimation accuracy test', () {
      final testCases = [
        {'text': 'Hello world', 'expected': 3},
        {'text': 'This is a longer message with more words', 'expected': 11},
        {'text': 'A' * 100, 'expected': 25}, // 100 chars = ~25 tokens
        {'text': 'A' * 1000, 'expected': 250}, // 1000 chars = ~250 tokens
      ];

      for (var testCase in testCases) {
        final result =
            TokenManager.estimateTokenCount(testCase['text'] as String);
        expect(result, testCase['expected']);
        print('Text: "${testCase['text']}", Estimated: $result tokens');
      }
    });

    test('Context strategy determination test', () {
      // Test Full Context Strategy (small conversation)
      final smallMessages = List.generate(
          10,
          (index) => Message(
                id: 'msg_$index',
                content: 'Test message $index with some content',
                type: index.isEven ? MessageType.user : MessageType.assistant,
                timestamp: DateTime.now().subtract(Duration(minutes: index)),
              ));

      final smallContext = TokenManager.manageConversationContext(
          smallMessages, 'Current prompt test');

      expect(smallContext['strategy'], 'full_context');
      print('Small conversation strategy: ${smallContext['strategy']}');
      print('Token efficiency: ${smallContext['tokenUsage']['efficiency']}%');

      // Test Trimmed Context Strategy (medium conversation)
      final mediumMessages = List.generate(
          50,
          (index) => Message(
                id: 'msg_$index',
                content:
                    'Test message $index with some longer content to simulate real conversation',
                type: index.isEven ? MessageType.user : MessageType.assistant,
                timestamp: DateTime.now().subtract(Duration(minutes: index)),
              ));

      final mediumContext = TokenManager.manageConversationContext(
          mediumMessages, 'Current prompt test for medium conversation');

      print('Medium conversation strategy: ${mediumContext['strategy']}');
      print('Token efficiency: ${mediumContext['tokenUsage']['efficiency']}%');

      // Test Summary + Recent Strategy (large conversation)
      final largeMessages = List.generate(
          150,
          (index) => Message(
                id: 'msg_$index',
                content:
                    'Test message $index with extensive content to simulate a very long conversation that would exceed token limits and require summarization strategy to maintain context while staying within API constraints',
                type: index.isEven ? MessageType.user : MessageType.assistant,
                timestamp: DateTime.now().subtract(Duration(minutes: index)),
              ));

      final largeContext = TokenManager.manageConversationContext(largeMessages,
          'Current prompt test for large conversation that needs optimization');

      print('Large conversation strategy: ${largeContext['strategy']}');
      print('Token efficiency: ${largeContext['tokenUsage']['efficiency']}%');
      print(
          'Total input tokens: ${largeContext['tokenUsage']['totalInputTokens']}');
      print(
          'Available budget: ${largeContext['tokenUsage']['availableBudget']}');
    });

    test('Performance benchmarking test', () {
      final messages = List.generate(
          100,
          (index) => Message(
                id: 'perf_msg_$index',
                content:
                    'Performance test message $index with moderate length content',
                type: index.isEven ? MessageType.user : MessageType.assistant,
                timestamp: DateTime.now().subtract(Duration(minutes: index)),
              ));

      final stopwatch = Stopwatch()..start();

      for (int i = 0; i < 100; i++) {
        TokenManager.manageConversationContext(
            messages, 'Performance test prompt');
      }

      stopwatch.stop();
      final avgTime = stopwatch.elapsedMilliseconds / 100;

      print('Average context management time: ${avgTime.toStringAsFixed(2)}ms');
      expect(avgTime, lessThan(10)); // Should be less than 10ms
    });

    test('Memory usage simulation test', () {
      final conversations = <List<Message>>[];

      // Simulate multiple conversations
      for (int conv = 0; conv < 10; conv++) {
        final messages = List.generate(
            20,
            (index) => Message(
                  id: 'conv${conv}_msg_$index',
                  content:
                      'Message $index in conversation $conv with some content',
                  type: index.isEven ? MessageType.user : MessageType.assistant,
                  timestamp: DateTime.now().subtract(Duration(minutes: index)),
                ));
        conversations.add(messages);
      }

      var totalTokens = 0;
      var totalMessages = 0;

      for (var conversation in conversations) {
        for (var message in conversation) {
          totalTokens += TokenManager.estimateTokenCount(message.content);
          totalMessages++;
        }
      }

      print('Total conversations: ${conversations.length}');
      print('Total messages: $totalMessages');
      print('Total estimated tokens: $totalTokens');
      print(
          'Average tokens per message: ${(totalTokens / totalMessages).toStringAsFixed(2)}');
    });
  });
}
