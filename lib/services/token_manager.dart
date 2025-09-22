import '../models/message.dart';
import '../config/context_config.dart';

extension ListExtension<T> on List<T> {
  List<T> takeLast(int count) {
    if (count >= length) return this;
    return skip(length - count).toList();
  }
}

class TokenManager {
  // Sử dụng cấu hình từ ContextConfig
  static int get _geminiFlashMaxTokens => ContextConfig.geminiFlashMaxTokens;
  static int get _maxOutputTokens => ContextConfig.maxOutputTokens;
  static int get _safetyMargin => ContextConfig.safetyMargin;
  static double get _tokensPerChar => ContextConfig.tokensPerChar;

  /// Estimates token count for a given text
  static int estimateTokenCount(String text) {
    return (text.length * _tokensPerChar).ceil();
  }

  /// Gets the available token budget for conversation history
  static int getHistoryTokenBudget() {
    return _geminiFlashMaxTokens - _maxOutputTokens - _safetyMargin;
  }

  /// Trims conversation history to fit within token limits
  static List<Map<String, dynamic>> trimConversationHistory(
    List<Message> messages,
    String currentPrompt,
  ) {
    final historyBudget = getHistoryTokenBudget();
    final currentPromptTokens = estimateTokenCount(currentPrompt);
    final availableForHistory = historyBudget - currentPromptTokens;

    if (availableForHistory <= 0) {
      return [];
    }

    final relevantMessages = messages
        .where((msg) => !msg.isLoading && msg.type != MessageType.system)
        .toList();

    final List<Map<String, dynamic>> trimmedHistory = [];
    int currentTokenCount = 0;

    for (int i = relevantMessages.length - 1; i >= 0; i--) {
      final message = relevantMessages[i];
      final messageTokens = estimateTokenCount(message.content);

      if (currentTokenCount + messageTokens > availableForHistory) {
        break;
      }

      trimmedHistory.insert(0, {
        'role': message.type == MessageType.user ? 'user' : 'model',
        'parts': [
          {'text': message.content}
        ]
      });

      currentTokenCount += messageTokens;
    }

    return trimmedHistory;
  }

  /// Creates an intelligent conversation summary
  static String createIntelligentSummary(List<Message> messages) {
    if (messages.isEmpty) return '';

    final userQuestions = <String>[];
    final assistantResponses = <String>[];

    for (var msg in messages) {
      if (msg.type == MessageType.user) {
        userQuestions.add(msg.content);
      } else if (msg.type == MessageType.assistant) {
        final summary = msg.content.length > 100
            ? '${msg.content.substring(0, 100)}...'
            : msg.content;
        assistantResponses.add(summary);
      }
    }

    final summary = StringBuffer();
    summary.writeln('Context tóm tắt cuộc hội thoại trước:');

    if (messages.length >= 2) {
      final recentMessages = messages.takeLast(4).toList();
      summary.writeln('Tương tác gần đây:');
      for (var i = 0; i < recentMessages.length && i < 2; i += 2) {
        if (i + 1 < recentMessages.length) {
          final user = recentMessages[i];
          final assistant = recentMessages[i + 1];
          if (user.type == MessageType.user) {
            final userSummary = user.content.length > 50
                ? '${user.content.substring(0, 50)}...'
                : user.content;
            final assistantSummary = assistant.content.length > 80
                ? '${assistant.content.substring(0, 80)}...'
                : assistant.content;
            summary.writeln('Q: $userSummary');
            summary.writeln('A: $assistantSummary');
          }
        }
      }
    }

    return summary.toString();
  }

  /// Manages conversation context with intelligent summarization
  static Map<String, dynamic> manageConversationContext(
    List<Message> messages,
    String currentPrompt,
  ) {
    final historyBudget = getHistoryTokenBudget();
    final currentPromptTokens = estimateTokenCount(currentPrompt);

    final strategy =
        _determineContextStrategy(messages, currentPrompt, historyBudget);

    List<Map<String, dynamic>> contextHistory = [];
    String? contextSummary;
    int historyTokens = 0;

    switch (strategy['type']) {
      case 'full_context':
        contextHistory = _convertMessagesToHistory(messages);
        historyTokens = _calculateHistoryTokens(contextHistory);
        break;

      case 'trimmed_context':
        final recentMessages =
            messages.takeLast(strategy['recentCount'] as int).toList();
        contextHistory = _convertMessagesToHistory(recentMessages);
        historyTokens = _calculateHistoryTokens(contextHistory);
        break;

      case 'summary_plus_recent':
        final summaryMessages = messages
            .take(messages.length - (strategy['recentCount'] as int))
            .toList();
        final recentMessages =
            messages.takeLast(strategy['recentCount'] as int).toList();

        contextSummary = createIntelligentSummary(summaryMessages);
        contextHistory = _convertMessagesToHistory(recentMessages);
        historyTokens = _calculateHistoryTokens(contextHistory) +
            estimateTokenCount(contextSummary);
        break;
    }

    return {
      'history': contextHistory,
      'summary': contextSummary,
      'strategy': strategy['type'],
      'strategyInfo': strategy,
      'tokenUsage': {
        'promptTokens': currentPromptTokens,
        'historyTokens': historyTokens,
        'summaryTokens':
            contextSummary != null ? estimateTokenCount(contextSummary) : 0,
        'totalInputTokens': currentPromptTokens + historyTokens,
        'availableBudget': historyBudget,
        'efficiency': _calculateContextEfficiency(strategy['type'], messages),
      }
    };
  }

  /// Calculate context efficiency based on strategy type and message retention
  static int _calculateContextEfficiency(
      String strategyType, List<Message> messages) {
    switch (strategyType) {
      case 'full_context':
        // Full context = 100% efficiency (no information loss)
        return 100;

      case 'trimmed_context':
        // Efficiency based on keeping most recent messages
        // Typically keeps 70-90% of context information
        return 85;

      case 'summary_plus_recent':
        // Lower efficiency due to summarization (information compression)
        // Summary provides context but with some information loss
        return 60;

      default:
        return 100;
    }
  }

  /// Determine the best context strategy based on token usage percentage
  static Map<String, dynamic> _determineContextStrategy(
    List<Message> messages,
    String currentPrompt,
    int historyBudget,
  ) {
    final totalMessages = messages.length;
    final currentPromptTokens = estimateTokenCount(currentPrompt);
    final availableForHistory = historyBudget - currentPromptTokens;

    // Calculate current conversation token usage
    final allMessagesTokens =
        _calculateHistoryTokens(_convertMessagesToHistory(messages));
    final tokenUsagePercent =
        (allMessagesTokens / availableForHistory * 100).clamp(0, 100);

    // Strategy 1: Full Context (0-70% token usage)
    if (tokenUsagePercent <= 70) {
      return {
        'type': 'full_context',
        'messageCount': totalMessages,
        'tokenUsagePercent': tokenUsagePercent.round(),
      };
    }

    // Strategy 2: Trimmed Context (70-90% token usage)
    if (tokenUsagePercent <= 90) {
      // Calculate how many recent messages we can fit
      final averageTokensPerMessage = allMessagesTokens / totalMessages;
      final maxRecentMessages =
          (availableForHistory * 0.8 / averageTokensPerMessage)
              .floor()
              .clamp(10, totalMessages);

      return {
        'type': 'trimmed_context',
        'recentCount': maxRecentMessages,
        'description':
            'Giữ $maxRecentMessages tin nhắn gần nhất (${tokenUsagePercent.round()}% token)',
        'messageCount': totalMessages,
        'tokenUsagePercent': tokenUsagePercent.round(),
      };
    }

    // Strategy 3: Summary + Recent (90-100% token usage)
    final averageTokensPerMessage = allMessagesTokens / totalMessages;
    final maxRecentMessages =
        (availableForHistory * 0.4 / averageTokensPerMessage)
            .floor()
            .clamp(5, 15);

    return {
      'type': 'summary_plus_recent',
      'recentCount': maxRecentMessages,
      'description':
          'Tóm tắt + $maxRecentMessages tin nhắn gần nhất (${tokenUsagePercent.round()}% token)',
      'messageCount': totalMessages,
      'summarizedCount': totalMessages - maxRecentMessages,
      'tokenUsagePercent': tokenUsagePercent.round(),
    };
  }

  /// Convert messages to API history format
  static List<Map<String, dynamic>> _convertMessagesToHistory(
      List<Message> messages) {
    return messages
        .where((msg) => !msg.isLoading && msg.type != MessageType.system)
        .map((msg) => {
              'role': msg.type == MessageType.user ? 'user' : 'model',
              'parts': [
                {'text': msg.content}
              ]
            })
        .toList();
  }

  /// Calculate total tokens for history messages
  static int _calculateHistoryTokens(List<Map<String, dynamic>> history) {
    return history
        .map((msg) => estimateTokenCount(msg['parts'][0]['text']))
        .fold<int>(0, (sum, tokens) => sum + tokens);
  }

  /// Validates if a request would exceed token limits
  static bool isWithinTokenLimits(
    List<Message> messages,
    String currentPrompt,
  ) {
    final context = manageConversationContext(messages, currentPrompt);
    final usage = context['tokenUsage'] as Map<String, dynamic>;
    return usage['totalInputTokens'] <= usage['availableBudget'];
  }

  /// Get detailed information about the context strategy being used
  static Map<String, dynamic> getContextStrategyInfo(
    List<Message> messages,
    String currentPrompt,
  ) {
    final context = manageConversationContext(messages, currentPrompt);
    final strategyInfo = context['strategyInfo'] as Map<String, dynamic>;
    final tokenUsage = context['tokenUsage'] as Map<String, dynamic>;

    return {
      'strategy': context['strategy'],
      'description': strategyInfo['description'] ?? 'Không có mô tả',
      'messageCount': strategyInfo['messageCount'] ?? 0,
      'recentCount': strategyInfo['recentCount'] ?? 0,
      'summarizedCount': strategyInfo['summarizedCount'] ?? 0,
      'tokenEfficiency': tokenUsage['efficiency'],
      'totalInputTokens': tokenUsage['totalInputTokens'],
      'availableBudget': tokenUsage['availableBudget'],
    };
  }

  /// Get context strategy name based on strategy type
  static String getStrategyName(String strategyType) {
    final config = ContextConfig.getStrategyConfig(strategyType);
    return config['name'] as String;
  }

  /// Get context strategy name based on message count (legacy method)
  static String getStrategyNameByMessageCount(int messageCount) {
    final config = ContextConfig.getStrategyConfigByMessageCount(messageCount);
    return config['name'] as String;
  }
}
