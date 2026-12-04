import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/analytics_providers.dart';
import '../../../../core/utils/currency_formatter.dart';

class CategoryExpensePieChart extends ConsumerStatefulWidget {
  final Function(String categoryId)? onCategoryTap;

  const CategoryExpensePieChart({super.key, this.onCategoryTap});

  @override
  ConsumerState<CategoryExpensePieChart> createState() => _CategoryExpensePieChartState();
}

class _CategoryExpensePieChartState extends ConsumerState<CategoryExpensePieChart> {
  int touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(analyticsSummaryProvider);
    final theme = Theme.of(context);

    if (summary.topCategories.isEmpty || summary.totalExpenseMinor == 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Text('Expenses by Category', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              Icon(Icons.pie_chart_outline, size: 60, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text('No expenses logged for this period.', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      );
    }

    final categories = summary.topCategories;

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Expenses by Category',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Pie Chart Widget
            SizedBox(
              height: 220,
              child: PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (FlTouchEvent event, pieTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          touchedIndex = -1;
                          return;
                        }
                        touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                      });

                      if (event is FlTapUpEvent &&
                          pieTouchResponse != null &&
                          pieTouchResponse.touchedSection != null) {
                        final index = pieTouchResponse.touchedSection!.touchedSectionIndex;
                        if (index >= 0 && index < categories.length) {
                          final selectedCat = categories[index];
                          ref.read(selectedCategoryFilterProvider.notifier).state = selectedCat.categoryId;
                          widget.onCategoryTap?.call(selectedCat.categoryId);
                        }
                      }
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: List.generate(categories.length, (i) {
                    final isTouched = i == touchedIndex;
                    final fontSize = isTouched ? 16.0 : 12.0;
                    final radius = isTouched ? 65.0 : 55.0;
                    final cat = categories[i];
                    final color = _parseColor(cat.color);

                    return PieChartSectionData(
                      color: color,
                      value: cat.totalMajor,
                      title: '${cat.percentage.toStringAsFixed(0)}%',
                      radius: radius,
                      titleStyle: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Legend below chart
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: categories.map((cat) {
                final color = _parseColor(cat.color);
                return InkWell(
                  onTap: () {
                    ref.read(selectedCategoryFilterProvider.notifier).state = cat.categoryId;
                    widget.onCategoryTap?.call(cat.categoryId);
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${cat.categoryName} (${CurrencyFormatter.format(cat.totalMajor)})',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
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
}
