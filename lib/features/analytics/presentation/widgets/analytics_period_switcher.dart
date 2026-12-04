import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../domain/entities/analytics_period.dart';

class AnalyticsPeriodSwitcher extends ConsumerWidget {
  const AnalyticsPeriodSwitcher({super.key});

  String _formatPeriodLabel(AnalyticsPeriod period) {
    switch (period.type) {
      case AnalyticsPeriodType.day:
        return DateFormat('EEE, MMM d, yyyy').format(period.startDate);
      case AnalyticsPeriodType.week:
        final start = DateFormat('MMM d').format(period.startDate);
        final end = DateFormat('MMM d, yyyy').format(period.endDate);
        return '$start - $end';
      case AnalyticsPeriodType.month:
        return DateFormat('MMMM yyyy').format(period.startDate);
      case AnalyticsPeriodType.year:
        return DateFormat('yyyy').format(period.startDate);
      case AnalyticsPeriodType.custom:
        final start = DateFormat('MMM d, yyyy').format(period.startDate);
        final end = DateFormat('MMM d, yyyy').format(period.endDate);
        return '$start - $end';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(analyticsPeriodProvider);
    final notifier = ref.read(analyticsPeriodProvider.notifier);
    final theme = Theme.of(context);

    return Column(
      children: [
        // Segmented Period Selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: AnalyticsPeriodType.values.map((type) {
              final isSelected = period.type == type;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: FilterChip(
                  label: Text(_getPeriodTypeName(type)),
                  selected: isSelected,
                  onSelected: (selected) async {
                    if (type == AnalyticsPeriodType.custom) {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        initialDateRange: DateTimeRange(
                          start: period.startDate,
                          end: period.endDate,
                        ),
                      );
                      if (picked != null) {
                        notifier.setCustomRange(picked.start, picked.end);
                      }
                    } else {
                      notifier.setPeriodType(type);
                    }
                  },
                  selectedColor: theme.colorScheme.primaryContainer,
                  checkmarkColor: theme.colorScheme.primary,
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),

        // Navigation Controls (< Label >)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => notifier.previousPeriod(),
              tooltip: 'Previous Period',
            ),
            Text(
              _formatPeriodLabel(period),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onBackground,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => notifier.nextPeriod(),
              tooltip: 'Next Period',
            ),
          ],
        ),
      ],
    );
  }

  String _getPeriodTypeName(AnalyticsPeriodType type) {
    switch (type) {
      case AnalyticsPeriodType.day:
        return 'Day';
      case AnalyticsPeriodType.week:
        return 'Week';
      case AnalyticsPeriodType.month:
        return 'Month';
      case AnalyticsPeriodType.year:
        return 'Year';
      case AnalyticsPeriodType.custom:
        return 'Custom';
    }
  }
}
