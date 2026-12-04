import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/analytics_providers.dart';
import '../../domain/entities/financial_feedback.dart';

class FinancialFeedbackSection extends ConsumerWidget {
  const FinancialFeedbackSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedbackList = ref.watch(financialFeedbackProvider);
    final theme = Theme.of(context);

    if (feedbackList.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Financial Insights & Feedback',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...feedbackList.map((item) => _buildFeedbackCard(context, item)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackCard(BuildContext context, FinancialFeedback item) {
    final theme = Theme.of(context);
    final colorScheme = _getSeverityColors(item.severity);

    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: colorScheme.backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(colorScheme.icon, color: colorScheme.textColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.observation,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('💡 Advice: ', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.textColor, fontSize: 13)),
              Expanded(
                child: Text(
                  item.actionableAdvice,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[800],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  _SeverityColorScheme _getSeverityColors(FeedbackSeverity severity) {
    switch (severity) {
      case FeedbackSeverity.danger:
        return _SeverityColorScheme(
          backgroundColor: Colors.red[50]!,
          borderColor: Colors.red[200]!,
          textColor: Colors.red[800]!,
          icon: Icons.error_outline,
        );
      case FeedbackSeverity.warning:
        return _SeverityColorScheme(
          backgroundColor: Colors.amber[50]!,
          borderColor: Colors.amber[300]!,
          textColor: Colors.amber[900]!,
          icon: Icons.warning_amber_rounded,
        );
      case FeedbackSeverity.success:
        return _SeverityColorScheme(
          backgroundColor: Colors.green[50]!,
          borderColor: Colors.green[200]!,
          textColor: Colors.green[800]!,
          icon: Icons.check_circle_outline,
        );
      case FeedbackSeverity.info:
        return _SeverityColorScheme(
          backgroundColor: Colors.blue[50]!,
          borderColor: Colors.blue[200]!,
          textColor: Colors.blue[800]!,
          icon: Icons.info_outline,
        );
    }
  }
}

class _SeverityColorScheme {
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final IconData icon;

  _SeverityColorScheme({
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.icon,
  });
}
