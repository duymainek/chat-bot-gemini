import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/message.dart';
import '../models/conversation.dart';
import '../services/gemini_service.dart';
import '../services/token_manager.dart';
import '../services/conversation_storage.dart';
import '../widgets/toast_notification.dart';

class ChatProvider with ChangeNotifier {
  final List<Message> _messages = [];
  final GeminiService _geminiService = GeminiService();
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _lastTokenUsage;
  final Map<String, Map<String, dynamic>> _messageTokenUsage = {};

  Conversation? _currentConversation;
  List<Conversation> _conversations = [];

  BuildContext? _context;

  List<Message> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMessages => _messages.isNotEmpty;

  /// Set context for toast notifications
  void setContext(BuildContext context) {
    _context = context;
  }

  /// Show toast notification with better error handling
  void _showToast({
    required String message,
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (_context != null) {
      ToastNotification.show(
        _context!,
        message: message,
        type: type,
        duration: duration,
      );
    }
  }

  /// Clear all recent conversations
  Future<void> clearRecentConversations() async {
    try {
      await ConversationStorage.clearAllConversations();
      _conversations.clear();
      _currentConversation = null;
      clearChat();

      _showToast(
        message: 'Đã xóa tất cả cuộc hội thoại',
        type: ToastType.success,
        duration: const Duration(seconds: 2),
      );

      notifyListeners();
    } catch (e) {
      _showToast(
        message: 'Lỗi khi xóa cuộc hội thoại',
        type: ToastType.error,
        duration: const Duration(seconds: 3),
      );
    }
  }

  Map<String, dynamic>? get lastTokenUsage => _lastTokenUsage;
  Conversation? get currentConversation => _currentConversation;
  List<Conversation> get conversations => List.unmodifiable(_conversations);

  /// Get token usage for a specific message
  Map<String, dynamic>? getTokenUsageForMessage(String messageId) {
    return _messageTokenUsage[messageId];
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void clearChat() {
    _messages.clear();
    _error = null;
    _isLoading = false;
    _lastTokenUsage = null;
    _messageTokenUsage.clear();
    notifyListeners();
  }

  /// Initialize provider and load conversations (always start with new chat)
  Future<void> initialize() async {
    await _loadConversations();

    clearChat();
    _currentConversation = null;
    await ConversationStorage.clearCurrentConversationId();
  }

  /// Load all conversations from storage
  Future<void> _loadConversations() async {
    try {
      _conversations = await ConversationStorage.getAllConversations();
      notifyListeners();
    } catch (e) {}
  }

  /// Load current conversation if exists
  Future<void> _loadCurrentConversation() async {
    try {
      final currentId = await ConversationStorage.getCurrentConversationId();
      if (currentId != null) {
        final conversation =
            await ConversationStorage.getConversation(currentId);
        if (conversation != null) {
          await loadConversation(conversation);
        }
      }
    } catch (e) {}
  }

  /// Create a new conversation
  Future<void> startNewConversation() async {
    if (_currentConversation != null) {
      await _saveCurrentConversation();
    }

    clearChat();

    _currentConversation = null;
    await ConversationStorage.clearCurrentConversationId();

    notifyListeners();
  }

  /// Load an existing conversation
  Future<void> loadConversation(Conversation conversation) async {
    if (_currentConversation != null &&
        _currentConversation!.id != conversation.id) {
      await _saveCurrentConversation();
    }

    _currentConversation = conversation;
    _messages.clear();
    _messages.addAll(conversation.messages);

    _messageTokenUsage.clear();
    if (conversation.messageTokenUsage != null) {
      _messageTokenUsage.addAll(conversation.messageTokenUsage!);
    }

    await ConversationStorage.setCurrentConversationId(conversation.id);

    _error = null;
    _isLoading = false;

    notifyListeners();
  }

  /// Delete a conversation
  Future<void> deleteConversation(String conversationId) async {
    try {
      await ConversationStorage.deleteConversation(conversationId);

      await _loadConversations();

      if (_currentConversation?.id == conversationId) {
        clearChat();
        _currentConversation = null;
      }

      notifyListeners();
    } catch (e) {}
  }

  /// Save current conversation to storage
  Future<void> _saveCurrentConversation() async {
    if (_currentConversation == null && _messages.isEmpty) return;

    try {
      Conversation conversationToSave;

      if (_currentConversation == null) {
        final firstUserMessage = _messages.firstWhere(
          (msg) => msg.isUser,
          orElse: () => Message(
            id: 'temp',
            content: 'New Chat',
            type: MessageType.user,
            timestamp: DateTime.now(),
          ),
        );

        conversationToSave = Conversation.create(
          firstMessage: firstUserMessage.content,
        ).copyWith(
          messages: List.from(_messages),
          messageTokenUsage: Map.from(_messageTokenUsage),
        );

        _currentConversation = conversationToSave;
        await ConversationStorage.setCurrentConversationId(
            conversationToSave.id);
      } else {
        conversationToSave = _currentConversation!.copyWith(
          messages: List.from(_messages),
          messageTokenUsage: Map.from(_messageTokenUsage),
          updatedAt: DateTime.now(),
        );

        _currentConversation = conversationToSave;
      }

      await ConversationStorage.saveConversation(conversationToSave);
      await _loadConversations();
    } catch (e) {}
  }

  Future<void> sendMessage(String content) async {
    if (content.trim().isEmpty) return;

    _error = null;

    final userMessage = Message(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content.trim(),
      type: MessageType.user,
      timestamp: DateTime.now(),
    );

    _messages.add(userMessage);
    notifyListeners();

    // Create streaming message
    final streamingMessage = Message(
      id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
      content: '',
      type: MessageType.assistant,
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    try {
      final contextInfo = _getOptimizedContext(content);
      final tokenUsage = contextInfo['tokenUsage'] as Map<String, dynamic>;

      _lastTokenUsage = tokenUsage;

      _messages.add(streamingMessage);
      _isLoading = true;
      notifyListeners();

      // Use streaming instead of single response
      String fullResponse = '';
      await for (final chunk in _geminiService.streamGenerateContent(
        content,
        messages: _messages,
      )) {
        fullResponse += chunk;

        // Update the streaming message with accumulated content
        final messageIndex =
            _messages.indexWhere((msg) => msg.id == streamingMessage.id);
        if (messageIndex != -1) {
          _messages[messageIndex] = _messages[messageIndex].copyWith(
            content: fullResponse,
          );
          notifyListeners();
        }
      }

      // Complete the streaming message
      final messageIndex =
          _messages.indexWhere((msg) => msg.id == streamingMessage.id);
      if (messageIndex != -1) {
        _messages[messageIndex] = _messages[messageIndex].copyWith(
          content: fullResponse,
          isStreaming: false,
        );
      }

      _messageTokenUsage[streamingMessage.id] = tokenUsage;

      _isLoading = false;

      await _saveCurrentConversation();

      notifyListeners();
    } catch (e) {
      _removeStreamingMessage();

      String errorMessage;
      ToastType toastType = ToastType.error;

      if (e is GeminiException) {
        errorMessage = e.userFriendlyMessage;
        _error = e.toString();

        if (e.type == GeminiErrorType.quotaExceeded) {
          toastType = ToastType.warning;
        }
      } else {
        errorMessage = 'Xin lỗi, có lỗi xảy ra. Vui lòng thử lại.';
        _error = e.toString();
      }

      _showToast(
        message: errorMessage,
        type: toastType,
        duration: const Duration(seconds: 4),
      );
      _isLoading = false;

      await _saveCurrentConversation();

      notifyListeners();
    }
  }

  /// Get optimized context for current conversation state
  Map<String, dynamic> _getOptimizedContext(String currentPrompt) {
    final standardContext =
        TokenManager.manageConversationContext(_messages, currentPrompt);

    if (_currentConversation != null && _messages.isNotEmpty) {
      final strategy = standardContext['strategy'];

      if (strategy == 'summary_plus_recent') {
        String enhancedSummary = standardContext['summary'] ?? '';

        enhancedSummary = '''
Cuộc hội thoại: "${_currentConversation!.title}"
Bắt đầu: ${_formatDateForContext(_currentConversation!.createdAt)}
Tổng số tin nhắn: ${_currentConversation!.messages.length}

$enhancedSummary
        '''
            .trim();

        return {
          ...standardContext,
          'summary': enhancedSummary,
        };
      }
    }

    return standardContext;
  }

  /// Format date for context summary
  String _formatDateForContext(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} ngày trước';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} giờ trước';
    } else {
      return '${difference.inMinutes} phút trước';
    }
  }

  List<Map<String, dynamic>> _formatForGemini(
      List<Map<String, dynamic>> history) {
    return history.map((msg) {
      return {
        'role': msg['type'] == 'user' ? 'user' : 'model',
        'parts': [
          {'text': msg['content']}
        ]
      };
    }).toList();
  }

  Future<void> retryLastMessage() async {
    if (_messages.isEmpty) return;

    Message? lastUserMessage;
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].isUser) {
        lastUserMessage = _messages[i];
        break;
      }
    }

    if (lastUserMessage != null) {
      _messages.removeWhere((msg) =>
          msg.timestamp.isAfter(lastUserMessage!.timestamp) ||
          msg.timestamp.isAtSameMomentAs(lastUserMessage.timestamp) &&
              !msg.isUser);

      await sendMessage(lastUserMessage.content);
    }
  }

  /// Safely remove loading message by finding it specifically
  void _removeLoadingMessage() {
    final loadingIndex = _messages.lastIndexWhere((msg) => msg.isLoading);
    if (loadingIndex != -1) {
      _messages.removeAt(loadingIndex);
    } else {
      if (_messages.isNotEmpty) {
        _messages.removeLast();
      }
    }
  }

  /// Safely remove streaming message by finding it specifically
  void _removeStreamingMessage() {
    final streamingIndex = _messages.lastIndexWhere((msg) => msg.isStreaming);
    if (streamingIndex != -1) {
      _messages.removeAt(streamingIndex);
    } else {
      if (_messages.isNotEmpty) {
        _messages.removeLast();
      }
    }
  }
}
