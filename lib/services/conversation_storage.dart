import 'dart:convert';
import '../models/conversation.dart';
import 'storage_helper.dart';

class ConversationStorage {
  static const String _conversationsKey = 'conversations';
  static const String _currentConversationKey = 'current_conversation_id';

  /// Save a conversation
  static Future<void> saveConversation(Conversation conversation) async {
    if (!StorageHelper.isAvailable) {
      return;
    }

    final existingConversations = await getAllConversations();

    final updatedConversations = <String, Conversation>{};

    for (final conv in existingConversations) {
      updatedConversations[conv.id] = conv;
    }

    updatedConversations[conversation.id] = conversation;

    final conversationsJson = updatedConversations.map(
      (key, value) => MapEntry(key, value.toJson()),
    );

    try {
      final jsonString = jsonEncode(conversationsJson);
      await StorageHelper.setString(_conversationsKey, jsonString);
    } catch (e) {
      rethrow;
    }
  }

  /// Get all conversations, sorted by updatedAt (newest first)
  static Future<List<Conversation>> getAllConversations() async {
    final conversationsString =
        await StorageHelper.getString(_conversationsKey);

    if (conversationsString == null) {
      return [];
    }

    try {
      final conversationsJson =
          jsonDecode(conversationsString) as Map<String, dynamic>;
      final conversations = <Conversation>[];

      for (final entry in conversationsJson.entries) {
        try {
          final conversation =
              Conversation.fromJson(entry.value as Map<String, dynamic>);
          conversations.add(conversation);
        } catch (e) {}
      }

      conversations.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

      return conversations;
    } catch (e) {
      return [];
    }
  }

  /// Get a specific conversation by ID
  static Future<Conversation?> getConversation(String id) async {
    final conversations = await getAllConversations();
    try {
      return conversations.firstWhere((conv) => conv.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Delete a conversation
  static Future<void> deleteConversation(String id) async {
    if (!StorageHelper.isAvailable) {
      return;
    }

    final existingConversations = await getAllConversations();

    final updatedConversations = <String, Conversation>{};

    for (final conv in existingConversations) {
      if (conv.id != id) {
        updatedConversations[conv.id] = conv;
      }
    }

    final conversationsJson = updatedConversations.map(
      (key, value) => MapEntry(key, value.toJson()),
    );

    await StorageHelper.setString(
        _conversationsKey, jsonEncode(conversationsJson));

    final currentId = await getCurrentConversationId();
    if (currentId == id) {
      await clearCurrentConversationId();
    }
  }

  /// Set current conversation ID
  static Future<void> setCurrentConversationId(String id) async {
    await StorageHelper.setString(_currentConversationKey, id);
  }

  /// Get current conversation ID
  static Future<String?> getCurrentConversationId() async {
    return await StorageHelper.getString(_currentConversationKey);
  }

  /// Clear current conversation ID
  static Future<void> clearCurrentConversationId() async {
    await StorageHelper.remove(_currentConversationKey);
  }

  /// Clear all conversations (for debugging or reset)
  static Future<void> clearAllConversations() async {
    await StorageHelper.remove(_conversationsKey);
    await StorageHelper.remove(_currentConversationKey);
  }

  /// Get conversations count
  static Future<int> getConversationsCount() async {
    final conversations = await getAllConversations();
    return conversations.length;
  }

  /// Search conversations by title or content
  static Future<List<Conversation>> searchConversations(String query) async {
    if (query.trim().isEmpty) return getAllConversations();

    final allConversations = await getAllConversations();
    final lowercaseQuery = query.toLowerCase();

    return allConversations.where((conversation) {
      final titleMatch =
          conversation.title.toLowerCase().contains(lowercaseQuery);
      final contentMatch = conversation.messages.any(
          (message) => message.content.toLowerCase().contains(lowercaseQuery));

      return titleMatch || contentMatch;
    }).toList();
  }

  /// Get storage size info (for debugging)
  static Future<Map<String, dynamic>> getStorageInfo() async {
    final conversationsString =
        await StorageHelper.getString(_conversationsKey);
    final conversations = await getAllConversations();

    return {
      'conversationsCount': conversations.length,
      'totalMessages':
          conversations.fold<int>(0, (sum, conv) => sum + conv.messages.length),
      'storageSize': conversationsString?.length ?? 0,
      'lastUpdated': conversations.isNotEmpty
          ? conversations.first.updatedAt.toIso8601String()
          : null,
    };
  }
}
