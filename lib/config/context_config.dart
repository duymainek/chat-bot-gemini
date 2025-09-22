class ContextConfig {
  // Ngưỡng số tin nhắn cho các chiến lược
  static const int fullContextThreshold = 20; // < 20 messages
  static const int trimmedContextThreshold = 100; // 20-100 messages
  // 100+ messages sẽ sử dụng Summary + Recent Strategy

  // Cấu hình cho Trimmed Context Strategy
  static const int minRecentMessagesForTrimmed = 15;
  static const int maxRecentMessagesForTrimmed = 25;
  static const int tokensPerMessageTrimmed = 200;

  // Cấu hình cho Summary + Recent Strategy
  static const int minRecentMessagesForSummary = 10;
  static const int maxRecentMessagesForSummary = 15;
  static const int tokensPerMessageSummary = 300;

  // Token limits
  static const int geminiFlashMaxTokens = 1048576;
  static const int maxOutputTokens = 8192;
  static const int safetyMargin = 500;
  static const double tokensPerChar = 0.25;

  // UI Configuration
  static const bool showContextStrategyWidget = true;
  static const bool showToastNotifications = true;
  static const int toastDurationSeconds = 3;

  // Debug/Logging Configuration
  static const bool enableGeminiRequestLogging = true;
  static const bool enableDetailedTokenLogging = true;
  static const bool enableResponseLogging = true;

  /// Get strategy configuration based on token usage percentage
  static Map<String, dynamic> getStrategyConfig(String strategyType,
      {int tokenUsagePercent = 0}) {
    switch (strategyType) {
      case 'full_context':
        return {
          'type': 'full_context',
          'name': 'Full Context Strategy',
          'tokenThreshold': '0-70%',
          'color': 'green',
          'icon': 'history',
        };
      case 'trimmed_context':
        return {
          'type': 'trimmed_context',
          'name': 'Trimmed Context Strategy',
          'tokenThreshold': '70-90%',
          'color': 'orange',
          'icon': 'compress',
        };
      case 'summary_plus_recent':
        return {
          'type': 'summary_plus_recent',
          'name': 'Summary + Recent Strategy',
          'tokenThreshold': '90-100%',
          'color': 'red',
          'icon': 'summarize',
        };
      default:
        return {
          'type': 'full_context',
          'name': 'Default Strategy',
          'description': 'Chiến lược mặc định',
          'tokenThreshold': '0-70%',
          'color': 'grey',
          'icon': 'info',
        };
    }
  }

  /// Get strategy configuration based on message count (legacy method for backward compatibility)
  static Map<String, dynamic> getStrategyConfigByMessageCount(
      int messageCount) {
    if (messageCount < fullContextThreshold) {
      return getStrategyConfig('full_context');
    } else if (messageCount <= trimmedContextThreshold) {
      return getStrategyConfig('trimmed_context');
    } else {
      return getStrategyConfig('summary_plus_recent');
    }
  }

  /// Check if strategy should be displayed in UI
  static bool shouldShowStrategy() => showContextStrategyWidget;

  /// Check if toast notifications should be shown
  static bool shouldShowToast() => showToastNotifications;

  /// Get toast duration
  static Duration getToastDuration() => Duration(seconds: toastDurationSeconds);

  /// Calculate available token budget for history
  static int getHistoryTokenBudget() {
    return geminiFlashMaxTokens - maxOutputTokens - safetyMargin;
  }

  /// Estimate token count for text
  static int estimateTokenCount(String text) {
    return (text.length * tokensPerChar).ceil();
  }

  /// Get efficiency color based on context retention percentage
  static String getEfficiencyColor(int efficiency) {
    if (efficiency >= 90) return 'green'; // Full or near-full context
    if (efficiency >= 60) return 'orange'; // Partial context with good coverage
    return 'red'; // Heavy compression or limited context
  }

  /// Validate configuration
  static bool validateConfig() {
    return fullContextThreshold > 0 &&
        trimmedContextThreshold > fullContextThreshold &&
        minRecentMessagesForTrimmed > 0 &&
        maxRecentMessagesForTrimmed > minRecentMessagesForTrimmed &&
        minRecentMessagesForSummary > 0 &&
        maxRecentMessagesForSummary > minRecentMessagesForSummary &&
        geminiFlashMaxTokens > maxOutputTokens + safetyMargin;
  }

  /// Get debug information
  static Map<String, dynamic> getDebugInfo() {
    return {
      'fullContextThreshold': fullContextThreshold,
      'trimmedContextThreshold': trimmedContextThreshold,
      'minRecentMessagesForTrimmed': minRecentMessagesForTrimmed,
      'maxRecentMessagesForTrimmed': maxRecentMessagesForTrimmed,
      'minRecentMessagesForSummary': minRecentMessagesForSummary,
      'maxRecentMessagesForSummary': maxRecentMessagesForSummary,
      'tokensPerMessageTrimmed': tokensPerMessageTrimmed,
      'tokensPerMessageSummary': tokensPerMessageSummary,
      'geminiFlashMaxTokens': geminiFlashMaxTokens,
      'maxOutputTokens': maxOutputTokens,
      'safetyMargin': safetyMargin,
      'tokensPerChar': tokensPerChar,
      'historyTokenBudget': getHistoryTokenBudget(),
      'configValid': validateConfig(),
    };
  }
}
