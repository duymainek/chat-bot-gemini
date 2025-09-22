import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/message.dart';
import 'token_usage_widget.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final VoidCallback? onRetry;
  final Map<String, dynamic>? tokenUsage;

  const MessageBubble({
    super.key,
    required this.message,
    this.onRetry,
    this.tokenUsage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isUser = message.isUser;
    final isSystem = message.type == MessageType.system;

    if (isSystem) {
      return _buildSystemMessage(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMessageBubble(context),
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              _formatTime(message.timestamp),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isUser
                    ? Colors.white70
                    : theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                fontSize: 11,
              ),
            ),
            if (message.hasError && onRetry != null) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: onRetry,
                child: Icon(
                  Icons.refresh,
                  size: 14,
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            if (!isUser &&
                !message.isLoading &&
                !message.isStreaming &&
                !message.hasError) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _copyToClipboard(context, message.content),
                child: Icon(
                  Icons.copy,
                  size: 14,
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                ),
              ),
              if (!isUser &&
                  tokenUsage != null &&
                  !message.isLoading &&
                  !message.isStreaming)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 4),
                  child: TokenUsageWidget(
                    tokenUsage: tokenUsage,
                    compact: true,
                  ),
                ),
              const SizedBox(width: 40),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildMessageBubble(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) _buildAvatar(context, false),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                color: isUser ? theme.primaryColor : theme.cardColor,
                borderRadius: BorderRadius.circular(16).copyWith(
                  topLeft: isUser ? null : const Radius.circular(4),
                  topRight: isUser ? const Radius.circular(4) : null,
                ),
                border: !isUser
                    ? Border.all(
                        color: theme.dividerColor,
                        width: 1,
                      )
                    : null,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.isLoading)
                    _buildLoadingContent(context)
                  else if (message.isStreaming)
                    _buildStreamingContent(context)
                  else
                    _buildMessageContent(context),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isUser) _buildAvatar(context, true),
        ],
      ),
    );
  }

  Widget _buildSystemMessage(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message.content,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, bool isUser) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isUser
            ? Theme.of(context).primaryColor
            : Theme.of(context).colorScheme.secondary,
        shape: BoxShape.circle,
      ),
      child: Icon(
        isUser ? Icons.person : Icons.smart_toy,
        color: Colors.white,
        size: 18,
      ),
    );
  }

  Widget _buildLoadingContent(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SpinKitThreeBounce(
          color: Theme.of(context).textTheme.bodyMedium?.color,
          size: 16,
        ),
        const SizedBox(width: 8),
        Text(
          'Thinking...',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
              ),
        ),
      ],
    );
  }

  Widget _buildStreamingContent(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Show the streamed content
        if (message.content.isNotEmpty) ...[
          if (_hasMarkdown(message.content))
            MarkdownBody(
              data: message.content,
              selectable: true,
              styleSheet: _buildMarkdownStyleSheet(context, isUser),
              onTapLink: (text, href, title) async {
                if (href != null) {
                  final uri = Uri.parse(href);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }
              },
              imageBuilder: (uri, title, alt) => Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    uri.toString(),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image,
                              color: theme.colorScheme.error),
                          const SizedBox(width: 8),
                          Text('Failed to load image: $alt'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            SelectableText(
              message.content,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: isUser ? Colors.white : theme.textTheme.bodyLarge?.color,
                height: 1.4,
              ),
            ),
          const SizedBox(height: 8),
        ],
        // Show typing indicator
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpinKitThreeBounce(
              color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
              size: 12,
            ),
            const SizedBox(width: 8),
            Text(
              'Streaming...',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMessageContent(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    if (_hasMarkdown(message.content)) {
      return MarkdownBody(
        data: message.content,
        selectable: true,
        styleSheet: _buildMarkdownStyleSheet(context, isUser),
        onTapLink: (text, href, title) async {
          if (href != null) {
            final uri = Uri.parse(href);
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }
        },
        imageBuilder: (uri, title, alt) => Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.dividerColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              uri.toString(),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.broken_image, color: theme.colorScheme.error),
                    const SizedBox(width: 8),
                    Text('Failed to load image: $alt'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      return SelectableText(
        message.content,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: isUser ? Colors.white : theme.textTheme.bodyLarge?.color,
          height: 1.4,
        ),
      );
    }
  }

  bool _hasMarkdown(String text) {
    final markdownPatterns = [
      RegExp(r'\*\*(.*?)\*\*'),
      RegExp(r'\*(.*?)\*'),
      RegExp(r'`(.*?)`'),
      RegExp(r'```(.*?)```', dotAll: true),
      RegExp(r'^#{1,6}\s+'),
      RegExp(r'^\* '),
      RegExp(r'^\d+\. '),
      RegExp(r'\[.*?\]\(.*?\)'),
    ];

    return markdownPatterns.any((pattern) => pattern.hasMatch(text));
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet(
      BuildContext context, bool isUser) {
    final theme = Theme.of(context);
    final baseColor = isUser ? Colors.white : theme.textTheme.bodyLarge?.color;

    return MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyLarge?.copyWith(
        color: baseColor,
        height: 1.4,
      ),
      h1: theme.textTheme.headlineLarge?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.bold,
      ),
      h2: theme.textTheme.headlineMedium?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.bold,
      ),
      h3: theme.textTheme.headlineSmall?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.bold,
      ),
      strong: theme.textTheme.bodyLarge?.copyWith(
        color: baseColor,
        fontWeight: FontWeight.bold,
      ),
      em: theme.textTheme.bodyLarge?.copyWith(
        color: baseColor,
        fontStyle: FontStyle.italic,
      ),
      code: theme.textTheme.bodyMedium?.copyWith(
        fontFamily: 'monospace',
        backgroundColor: isUser
            ? Colors.white.withOpacity(0.2)
            : theme.colorScheme.surfaceVariant,
        color: baseColor,
      ),
      codeblockDecoration: BoxDecoration(
        color: isUser
            ? Colors.white.withOpacity(0.1)
            : theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isUser ? Colors.white.withOpacity(0.3) : theme.dividerColor,
        ),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      blockquoteDecoration: BoxDecoration(
        color: isUser
            ? Colors.white.withOpacity(0.1)
            : theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(4),
        border: Border(
          left: BorderSide(
            color: isUser ? Colors.white : theme.primaryColor,
            width: 4,
          ),
        ),
      ),
      a: TextStyle(
        color: isUser ? Colors.white : theme.primaryColor,
        decoration: TextDecoration.underline,
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
