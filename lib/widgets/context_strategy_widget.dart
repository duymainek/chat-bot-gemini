import 'package:flutter/material.dart';
import '../services/token_manager.dart';
import '../models/message.dart';
import '../config/context_config.dart';

class ContextStrategyWidget extends StatelessWidget {
  final List<Message> messages;
  final String currentPrompt;

  const ContextStrategyWidget({
    super.key,
    required this.messages,
    this.currentPrompt = '',
  });

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty || !ContextConfig.shouldShowStrategy()) {
      return const SizedBox.shrink();
    }

    final strategyInfo =
        TokenManager.getContextStrategyInfo(messages, currentPrompt);
    final strategy = strategyInfo['strategy'] as String;
    final efficiency = strategyInfo['tokenEfficiency'] as int;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getStrategyColor(strategy).withOpacity(0.1),
        border: Border.all(
          color: _getStrategyColor(strategy).withOpacity(0.3),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            _getStrategyIcon(strategy),
            color: _getStrategyColor(strategy),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TokenManager.getStrategyName(strategy),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _getStrategyColor(strategy),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
              ],
            ),
          ),
          Tooltip(
            message: 'Context Retention:}',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _getEfficiencyColor(efficiency).withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${efficiency}%',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _getEfficiencyColor(efficiency),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStrategyColor(String strategy) {
    final config = ContextConfig.getStrategyConfig(strategy);
    final colorName = config['color'] as String;

    switch (colorName) {
      case 'green':
        return Colors.green;
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStrategyIcon(String strategy) {
    final config = ContextConfig.getStrategyConfig(strategy);
    final iconName = config['icon'] as String;

    switch (iconName) {
      case 'history':
        return Icons.history;
      case 'compress':
        return Icons.compress;
      case 'summarize':
        return Icons.summarize;
      default:
        return Icons.info;
    }
  }

  Color _getEfficiencyColor(int efficiency) {
    final colorName = ContextConfig.getEfficiencyColor(efficiency);
    switch (colorName) {
      case 'green':
        return Colors.green;
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
