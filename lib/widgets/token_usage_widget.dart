import 'package:flutter/material.dart';

class TokenUsageWidget extends StatelessWidget {
  final Map<String, dynamic>? tokenUsage;
  final bool compact;

  const TokenUsageWidget({
    super.key,
    this.tokenUsage,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (tokenUsage == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final total = tokenUsage!['totalInputTokens'] as int;
    final budget = tokenUsage!['availableBudget'] as int;
    final efficiency = tokenUsage!['efficiency'] as int;

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 4),
            Text(
              '${(total / 1000).toStringAsFixed(1)}K tokens',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getEfficiencyIcon(efficiency),
            size: 16,
            color: _getEfficiencyColor(efficiency, theme),
          ),
          const SizedBox(width: 6),
          Text(
            '${(total / 1000).toStringAsFixed(1)}K/${(budget / 1000).toStringAsFixed(1)}K tokens',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: theme.dividerColor.withOpacity(0.3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (total / budget).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: _getEfficiencyColor(efficiency, theme),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getEfficiencyIcon(int efficiency) {
    if (efficiency >= 70) return Icons.eco;
    if (efficiency >= 40) return Icons.speed;
    return Icons.warning;
  }

  Color _getEfficiencyColor(int efficiency, ThemeData theme) {
    if (efficiency >= 70) return Colors.green;
    if (efficiency >= 40) return Colors.orange;
    return theme.colorScheme.error;
  }
}
