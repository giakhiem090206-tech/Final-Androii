import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../../core/utils/currency_formatter.dart';

class IncomeVsExpenseChart extends ConsumerWidget {
  const IncomeVsExpenseChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aggregates = ref.watch(monthlyHistoryAggregatesProvider);
    final theme = Theme.of(context);

    // Limit to last 6-12 months
    final historyList = aggregates.length > 12
        ? aggregates.sublist(aggregates.length - 12)
        : aggregates;

    if (historyList.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Text('Income vs Expense History', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Icon(Icons.bar_chart, size: 50, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Text('No historical aggregate data available yet.', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      );
    }

    double maxY = 0.0;
    for (final agg in historyList) {
      if (agg.totalIncomeMajor > maxY) maxY = agg.totalIncomeMajor;
      if (agg.totalExpenseMajor > maxY) maxY = agg.totalExpenseMajor;
    }
    if (maxY == 0.0) maxY = 100.0;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Income vs Expense (Monthly)', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    _buildLegendItem('Income', Colors.green),
                    const SizedBox(width: 12),
                    _buildLegendItem('Expense', Colors.red),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 210,
              child: BarChart(
                BarChartData(
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final agg = historyList[groupIndex];
                        final isIncome = rodIndex == 0;
                        final label = isIncome ? 'Income' : 'Expense';
                        final val = isIncome ? agg.totalIncomeMajor : agg.totalExpenseMajor;
                        return BarTooltipItem(
                          '${agg.yearMonth}\n$label: ${CurrencyFormatter.format(val)}',
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= historyList.length) return const SizedBox.shrink();
                          final ym = historyList[index].yearMonth;
                          try {
                            final date = DateFormat('yyyy-MM').parse(ym);
                            return Padding(
                              padding: const EdgeInsets.only(top: 6.0),
                              child: Text(
                                DateFormat('MMM').format(date),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                              ),
                            );
                          } catch (_) {
                            return Text(ym, style: const TextStyle(fontSize: 9));
                          }
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(historyList.length, (i) {
                    final agg = historyList[i];
                    return BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: agg.totalIncomeMajor,
                          color: Colors.green,
                          width: 10,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        BarChartRodData(
                          toY: agg.totalExpenseMajor,
                          color: Colors.redAccent,
                          width: 10,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ],
                    );
                  }),
                  maxY: maxY * 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
