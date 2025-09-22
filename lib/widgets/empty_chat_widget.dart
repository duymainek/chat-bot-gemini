import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

class EmptyChatWidget extends StatelessWidget {
  const EmptyChatWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: theme.primaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.smart_toy_rounded,
                size: 60,
                color: theme.primaryColor,
              ),
            ),
            const SizedBox(height: 32),
            AnimatedTextKit(
              animatedTexts: [
                TypewriterAnimatedText(
                  'Hello! Start a new conversation',
                  textStyle: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.primaryColor,
                  ),
                  speed: const Duration(milliseconds: 100),
                ),
              ],
              totalRepeatCount: 1,
            ),
            const SizedBox(height: 16),
            Text(
              'Ready to help with questions, creative tasks, analysis, and more. What would you like to explore today?',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.textTheme.bodyLarge?.color?.withOpacity(0.7),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            _buildSuggestedPrompts(context),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestedPrompts(BuildContext context) {
    final theme = Theme.of(context);
    final prompts = [
      {
        'icon': Icons.lightbulb_outline,
        'text': 'Explain a complex topic',
        'prompt': 'Explain quantum computing in simple terms',
      },
      {
        'icon': Icons.code,
        'text': 'Help with coding',
        'prompt': 'Write a Python function to reverse a string',
      },
      {
        'icon': Icons.create,
        'text': 'Creative writing',
        'prompt': 'Write a short story about time travel',
      },
      {
        'icon': Icons.analytics,
        'text': 'Analyze data',
        'prompt': 'What are the key trends in renewable energy?',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Try asking me about:',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.textTheme.titleMedium?.color?.withOpacity(0.8),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: prompts
              .map((prompt) => _buildPromptChip(
                    context,
                    prompt['icon'] as IconData,
                    prompt['text'] as String,
                    prompt['prompt'] as String,
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildPromptChip(
      BuildContext context, IconData icon, String text, String prompt) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: theme.primaryColor,
            ),
            const SizedBox(width: 8),
            Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color?.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
