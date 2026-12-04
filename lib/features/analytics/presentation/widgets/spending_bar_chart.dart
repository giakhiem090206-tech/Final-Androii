import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transaction/domain/entities/transaction_type.dart';

class SpendingBarChart extends ConsumerStatefulWidget {
  final Function(DateTime date)? onDaySelected;

  const SpendingBarChart({super.key, this.onDaySelected});

  @override
  ConsumerState<SpendingBarChart> createState() => _SpendingBarChartState();
}

class _SpendingBarChartState extends ConsumerState<SpendingBarChart> {
  int touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(analyticsPeriodProvider);
    final txs = ref.watch(periodTransactionsProvider);
    final theme = Theme.of(context);

    // Group expenses by day/date within period
    final Map<String, double> dailySpending = {};
    final Map<String, DateTime> dateMap = {};

    for (final tx in txs) {
      if (tx.type == TransactionType.expense) {
        final dayStr = DateFormat('yyyy-MM-dd').format(tx.date);
        dailySpending[dayStr] = (dailySpending[dayStr] ?? 0.0) + (tx.amountMinor / 100.0);
        dateMap[dayStr] = DateTime(tx.date.year, tx.date.month, tx.date.day);
      }
    }

    // Generate timeline of days in period
    final List<String> days = [];
    DateTime cursor = period.startDate;
    while (!cursor.isAfter(period.endDate)) {
      final dayStr = DateFormat('yyyy-MM-dd').format(cursor);
      days.add(dayStr);
      dateMap[dayStr] = DateTime(cursor.year, cursor.month, cursor.day);
      cursor = cursor.add(const Duration(days: 1));
      if (days.length > 31) break; // limit to max 31 bars
    }

    double maxVal = 0.0;
    for (final d in days) {
      final val = dailySpending[d] ?? 0.0;
      if (val > maxVal) maxVal = val;
    }
    if (maxVal == 0.0) maxVal = 100.0;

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
                Text('Daily Spending Trend', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                Text(
                  'Tap bar to view day details',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  barTouchData: BarTouchData(
                    touchCallback: (FlTouchEvent event, barTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            barTouchResponse == null ||
                            barTouchResponse.spot == null) {
                          touchedIndex = -1;
                          return;
                        }
                        touchedIndex = barTouchResponse.spot!.touchedBarGroupIndex;
                      });

                      if (event is FlTapUpEvent &&
                          barTouchResponse != null &&
                          barTouchResponse.spot != null) {
                        final index = barTouchResponse.spot!.touchedBarGroupIndex;
                        if (index >= 0 && index < days.length) {
                          final dayStr = days[index];
                          final date = dateMap[dayStr];
                          if (date != null) {
                            ref.read(selectedDayFilterProvider.notifier).state = date;
                            widget.onDaySelected?.call(date);
                          }
                        }
                      }
                    },
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final dayStr = days[groupIndex];
                        final val = dailySpending[dayStr] ?? 0.0;
                        return BarTooltipItem(
                          '${DateFormat('MMM d').format(dateMap[dayStr]!)}\n${CurrencyFormatter.format(val)}',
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
                          if (index < 0 || index >= days.length) return const SizedBox.shrink();
                          final date = dateMap[days[index]]!;
                          // Show title every N days depending on total days
                          final step = days.length > 15 ? (days.length / 6).ceil() : 1;
                          if (index % step != 0 && index != days.length - 1) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: Text(
                              DateFormat('M/d').format(date),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(days.length, (i) {
                    final isTouched = i == touchedIndex;
                    final dayStr = days[i];
                    final val = dailySpending[dayStr] ?? 0.0;

                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: val,
                          color: isTouched ? theme.colorScheme.primary : Colors.redAccent.withOpacity(0.7),
                          width: days.length > 20 ? 8 : 14,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }),
                  maxY: maxVal * 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
