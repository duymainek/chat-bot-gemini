import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';
import '../models/conversation.dart';

class ConversationSidebar extends StatefulWidget {
  const ConversationSidebar({super.key});

  @override
  State<ConversationSidebar> createState() => _ConversationSidebarState();
}

class _ConversationSidebarState extends State<ConversationSidebar> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: 280,
      child: Container(
        color: const Color(0xFF171717),
        child: SafeArea(
          child: Column(
            children: [
              _buildSearchBar(),
              _buildNewChatButton(),
              Expanded(
                child: _buildConversationsList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2F2F2F),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF404040)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _searchQuery = value.toLowerCase();
          });
        },
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(
          hintText: 'Search for chats',
          hintStyle: TextStyle(color: Color(0xFF8E8E8E)),
          prefixIcon: Icon(Icons.search, color: Color(0xFF8E8E8E)),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildNewChatButton() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Consumer<ChatProvider>(
        builder: (context, chatProvider, child) {
          return InkWell(
            onTap: () async {
              await chatProvider.startNewConversation();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: const Row(
                children: [
                  Icon(Icons.edit, size: 16, color: Colors.white),
                  SizedBox(width: 12),
                  Text(
                    'New chat',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConversationsList() {
    return Consumer<ChatProvider>(
      builder: (context, chatProvider, child) {
        final filteredConversations =
            _getFilteredConversations(chatProvider.conversations);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent',
                    style: TextStyle(
                      color: Color(0xFF8E8E8E),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  if (filteredConversations.isNotEmpty)
                    GestureDetector(
                      onTap: () => _showClearRecentDialog(chatProvider),
                      child: const Icon(
                        Icons.clear_all,
                        size: 16,
                        color: Color(0xFF8E8E8E),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: filteredConversations.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: filteredConversations.length,
                      itemBuilder: (context, index) {
                        final conversation = filteredConversations[index];
                        final isCurrentConversation =
                            chatProvider.currentConversation?.id ==
                                conversation.id;

                        return _buildConversationTile(
                          conversation,
                          isCurrentConversation,
                          chatProvider,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  List<Conversation> _getFilteredConversations(
      List<Conversation> conversations) {
    if (_searchQuery.isEmpty) return conversations;

    return conversations.where((conversation) {
      return conversation.title.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 48,
              color: Color(0xFF8E8E8E),
            ),
            SizedBox(height: 16),
            Text(
              'No recent conversations',
              style: TextStyle(
                color: Color(0xFF8E8E8E),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Your conversation history will appear here',
              style: TextStyle(
                color: Color(0xFF666666),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationTile(
    Conversation conversation,
    bool isCurrentConversation,
    ChatProvider chatProvider,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: InkWell(
        onTap: () async {
          if (!isCurrentConversation) {
            await chatProvider.loadConversation(conversation);
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          }
        },
        onLongPress: () {
          _showDeleteDialog(conversation, chatProvider);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isCurrentConversation ? const Color(0xFF343541) : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  conversation.title,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    fontWeight: isCurrentConversation
                        ? FontWeight.w500
                        : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isCurrentConversation) const SizedBox(width: 8),
              if (isCurrentConversation)
                Container(
                  width: 3,
                  height: 3,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(Conversation conversation, ChatProvider chatProvider) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2F2F2F),
          title: const Text(
            'Delete Conversation',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Delete "${conversation.title}"?',
            style: const TextStyle(color: Color(0xFF8E8E8E)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF8E8E8E)),
              ),
            ),
            TextButton(
              onPressed: () async {
                await chatProvider.deleteConversation(conversation.id);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showClearRecentDialog(ChatProvider chatProvider) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2F2F2F),
          title: const Text(
            'Clear Recent Conversations',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'This will permanently delete all recent conversations. This action cannot be undone.',
            style: TextStyle(color: Color(0xFF8E8E8E)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF8E8E8E)),
              ),
            ),
            TextButton(
              onPressed: () async {
                await chatProvider.clearRecentConversations();
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pop();
                }
              },
              child: const Text(
                'Clear All',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }
}
