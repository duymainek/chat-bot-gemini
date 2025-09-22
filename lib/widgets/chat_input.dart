import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';

class ChatInput extends StatefulWidget {
  final Function(String) onSendMessage;

  const ChatInput({
    super.key,
    required this.onSendMessage,
  });

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _canSend = false;
  bool _wasLoading = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final canSend = _controller.text.trim().isNotEmpty;
    if (_canSend != canSend) {
      setState(() {
        _canSend = canSend;
      });
    }
  }

  void _sendMessage() {
    if (!_canSend) return;

    final message = _controller.text.trim();
    if (message.isNotEmpty) {
      _controller.clear();
      widget.onSendMessage(message);
      // Maintain focus immediately after clearing
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _focusNode.canRequestFocus) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: theme.dividerColor,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Consumer<ChatProvider>(
                        builder: (context, chatProvider, child) {
                          // Auto-focus when loading finishes
                          if (_wasLoading && !chatProvider.isLoading) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && _focusNode.canRequestFocus) {
                                _focusNode.requestFocus();
                              }
                            });
                          }
                          _wasLoading = chatProvider.isLoading;

                          return TextField(
                            controller: _controller,
                            focusNode: _focusNode,
                            enabled: !chatProvider.isLoading,
                            maxLines: 5,
                            minLines: 1,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            decoration: InputDecoration(
                              hintText: chatProvider.isLoading
                                  ? 'AI is thinking...'
                                  : 'Ask me anything...',
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                            ),
                            style: theme.textTheme.bodyLarge,
                          );
                        },
                      ),
                    ),
                    if (_controller.text.length > 100)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '${_controller.text.length}/2000',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _controller.text.length > 1800
                                ? theme.colorScheme.error
                                : theme.textTheme.bodySmall?.color
                                    ?.withOpacity(0.6),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Consumer<ChatProvider>(
              builder: (context, chatProvider, child) {
                return Container(
                  decoration: BoxDecoration(
                    color: _canSend && !chatProvider.isLoading
                        ? theme.primaryColor
                        : theme.disabledColor,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: (_canSend && !chatProvider.isLoading)
                        ? _sendMessage
                        : null,
                    icon: chatProvider.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                theme.colorScheme.onPrimary,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                          ),
                    splashRadius: 24,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
