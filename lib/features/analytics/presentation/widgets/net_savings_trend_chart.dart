import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../../core/utils/currency_formatter.dart';

class NetSavingsTrendChart extends ConsumerWidget {
  const NetSavingsTrendChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aggregates = ref.watch(monthlyHistoryAggregatesProvider);
    final theme = Theme.of(context);

    final historyList = aggregates.length > 12
        ? aggregates.sublist(aggregates.length - 12)
        : aggregates;

    if (historyList.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Text('Net Savings Trend', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Icon(Icons.show_chart, size: 50, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Text('No net savings data available.', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      );
    }

    final spots = <FlSpot>[];
    double minY = 0.0;
    double maxY = 0.0;

    for (int i = 0; i < historyList.length; i++) {
      final savings = historyList[i].netSavingsMajor;
      spots.add(FlSpot(i.toDouble(), savings));
      if (savings < minY) minY = savings;
      if (savings > maxY) maxY = savings;
    }

    final absMax = (maxY.abs() > minY.abs() ? maxY.abs() : minY.abs());
    final rangeY = absMax > 0 ? absMax * 1.25 : 100.0;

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
                Text('Net Savings Trend', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                Text(
                  'Monthly Surplus',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final index = spot.x.toInt();
                          if (index < 0 || index >= historyList.length) return null;
                          final agg = historyList[index];
                          return LineTooltipItem(
                            '${agg.yearMonth}\nSavings: ${CurrencyFormatter.format(spot.y)}',
                            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: rangeY > 0 ? rangeY / 2 : 50,
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (value != index.toDouble() || index < 0 || index >= historyList.length) {
                            return const SizedBox.shrink();
                          }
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
                  minY: -rangeY,
                  maxY: rangeY,
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: 0,
                        color: Colors.grey.withOpacity(0.5),
                        strokeWidth: 1.5,
                        dashArray: [4, 4],
                      ),
                    ],
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: theme.colorScheme.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: theme.colorScheme.primary.withOpacity(0.15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
