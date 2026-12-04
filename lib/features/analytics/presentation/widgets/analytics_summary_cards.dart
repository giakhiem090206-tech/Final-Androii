import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/analytics_providers.dart';
import '../../../../core/utils/currency_formatter.dart';

class AnalyticsSummaryCards extends ConsumerWidget {
  const AnalyticsSummaryCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(analyticsSummaryProvider);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Grid / Row of main stat cards
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                context,
                title: 'Total Income',
                amount: CurrencyFormatter.format(summary.totalIncomeMajor),
                icon: Icons.arrow_downward_rounded,
                iconColor: Colors.green,
                changePercentage: summary.incomeChangePercentage,
                isIncome: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                context,
                title: 'Total Expense',
                amount: CurrencyFormatter.format(summary.totalExpenseMajor),
                icon: Icons.arrow_upward_rounded,
                iconColor: Colors.red,
                changePercentage: summary.expenseChangePercentage,
                isIncome: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Net Savings', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.format(summary.netSavingsMajor),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: summary.netSavingsMinor >= 0 ? Colors.blue[700] : Colors.red[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Savings Rate', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            summary.savingsRate >= 20 ? Icons.sentiment_very_satisfied : Icons.pie_chart_outline,
                            color: summary.savingsRate >= 20 ? Colors.green : Colors.orange,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${summary.savingsRate.toStringAsFixed(1)}%',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: summary.savingsRate >= 20 ? Colors.green[700] : Colors.orange[800],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Top 3 Expense Categories Breakdown
        if (summary.topCategories.isNotEmpty) ...[
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Top Expense Categories',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Total: ${CurrencyFormatter.format(summary.totalExpenseMajor)}',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...summary.topCategories.take(3).map((cat) {
                    final color = _parseColor(cat.color);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: color.withOpacity(0.2),
                                    child: Icon(_getCategoryIcon(cat.icon), size: 14, color: color),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(cat.categoryName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                              Text(
                                '${CurrencyFormatter.format(cat.totalMajor)} (${cat.percentage.toStringAsFixed(1)}%)',
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: (cat.percentage / 100.0).clamp(0.0, 1.0),
                            backgroundColor: Colors.grey[200],
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required String title,
    required String amount,
    required IconData icon,
    required Color iconColor,
    required double changePercentage,
    required bool isIncome,
  }) {
    final theme = Theme.of(context);
    final isIncrease = changePercentage >= 0;
    final changeColor = isIncome
        ? (isIncrease ? Colors.green : Colors.red)
        : (isIncrease ? Colors.red : Colors.green);

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: iconColor.withOpacity(0.15),
                  child: Icon(icon, color: iconColor, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              amount,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  isIncrease ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                  color: changeColor,
                  size: 18,
                ),
                Text(
                  '${changePercentage.abs().toStringAsFixed(1)}% vs prev',
                  style: theme.textTheme.bodySmall?.copyWith(color: changeColor, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _parseColor(String colorHex) {
    try {
      final hex = colorHex.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return Colors.blue;
    }
  }

  IconData _getCategoryIcon(String iconName) {
    switch (iconName) {
      case 'fastfood':
      case 'food':
        return Icons.fastfood;
      case 'shopping_cart':
      case 'shopping':
        return Icons.shopping_cart;
      case 'home':
        return Icons.home;
      case 'directions_car':
      case 'transport':
        return Icons.directions_car;
      case 'movie':
      case 'entertainment':
        return Icons.movie;
      case 'medical_services':
      case 'health':
        return Icons.medical_services;
      case 'work':
      case 'salary':
        return Icons.work;
      default:
        return Icons.category;
    }
  }
}
