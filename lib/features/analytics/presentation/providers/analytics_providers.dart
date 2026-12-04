import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/aggregate_repository_impl.dart';
import '../../domain/entities/analytics_period.dart';
import '../../domain/entities/analytics_summary.dart';
import '../../domain/entities/financial_feedback.dart';
import '../../domain/entities/monthly_aggregate_entity.dart';
import '../../domain/repositories/aggregate_repository.dart';
import '../../domain/services/aggregate_recalculator_service.dart';
import '../../domain/services/export_report_service.dart';
import '../../domain/services/financial_feedback_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../transaction/domain/entities/category_entity.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';

// Repositories & Services
final aggregateRepositoryProvider = Provider<AggregateRepository>((ref) {
  return AggregateRepositoryImpl();
});

final aggregateRecalculatorServiceProvider = Provider<AggregateRecalculatorService>((ref) {
  return AggregateRecalculatorService(ref.watch(aggregateRepositoryProvider));
});

final financialFeedbackServiceProvider = Provider<FinancialFeedbackService>((ref) {
  return FinancialFeedbackService();
});

final exportReportServiceProvider = Provider<ExportReportService>((ref) {
  return ExportReportService();
});

// Period Switcher Notifier
class AnalyticsPeriodNotifier extends StateNotifier<AnalyticsPeriod> {
  AnalyticsPeriodNotifier() : super(AnalyticsPeriod.forMonth(DateTime.now()));

  void setPeriodType(AnalyticsPeriodType type) {
    final now = DateTime.now();
    switch (type) {
      case AnalyticsPeriodType.day:
        state = AnalyticsPeriod.forDay(now);
        break;
      case AnalyticsPeriodType.week:
        state = AnalyticsPeriod.forWeek(now);
        break;
      case AnalyticsPeriodType.month:
        state = AnalyticsPeriod.forMonth(now);
        break;
      case AnalyticsPeriodType.year:
        state = AnalyticsPeriod.forYear(now);
        break;
      case AnalyticsPeriodType.custom:
        state = AnalyticsPeriod.custom(
          now.subtract(const Duration(days: 30)),
          now,
        );
        break;
    }
  }

  void previousPeriod() {
    state = state.previousPeriod();
  }

  void nextPeriod() {
    state = state.nextPeriod();
  }

  void setCustomRange(DateTime start, DateTime end) {
    state = AnalyticsPeriod.custom(start, end);
  }
}

final analyticsPeriodProvider = StateNotifierProvider<AnalyticsPeriodNotifier, AnalyticsPeriod>((ref) {
  return AnalyticsPeriodNotifier();
});

// Selection filters for Interactive Chart Drill-down
final selectedCategoryFilterProvider = StateProvider<String?>((ref) => null);
final selectedDayFilterProvider = StateProvider<DateTime?>((ref) => null);

// Transactions in current selected Period
final periodTransactionsProvider = Provider<List<TransactionEntity>>((ref) {
  final transactionsAsync = ref.watch(transactionsStreamProvider);
  final period = ref.watch(analyticsPeriodProvider);

  return transactionsAsync.maybeWhen(
    data: (txs) {
      return txs.where((tx) {
        if (tx.isHidden) return false;
        return !tx.date.isBefore(period.startDate) && !tx.date.isAfter(period.endDate);
      }).toList();
    },
    orElse: () => [],
  );
});

// Transactions in previous Period (for comparison)
final previousPeriodTransactionsProvider = Provider<List<TransactionEntity>>((ref) {
  final transactionsAsync = ref.watch(transactionsStreamProvider);
  final currentPeriod = ref.watch(analyticsPeriodProvider);
  final prevPeriod = currentPeriod.previousPeriod();

  return transactionsAsync.maybeWhen(
    data: (txs) {
      return txs.where((tx) {
        if (tx.isHidden) return false;
        return !tx.date.isBefore(prevPeriod.startDate) && !tx.date.isAfter(prevPeriod.endDate);
      }).toList();
    },
    orElse: () => [],
  );
});

// Category Map Provider (ID -> CategoryEntity)
final categoryMapProvider = Provider<Map<String, CategoryEntity>>((ref) {
  final categoriesAsync = ref.watch(categoriesStreamProvider);
  return categoriesAsync.maybeWhen(
    data: (categories) => {for (var c in categories) c.id: c},
    orElse: () => {},
  );
});

// Current Period Summary
final analyticsSummaryProvider = Provider<AnalyticsSummary>((ref) {
  final currentTxs = ref.watch(periodTransactionsProvider);
  final prevTxs = ref.watch(previousPeriodTransactionsProvider);
  final categoryMap = ref.watch(categoryMapProvider);

  return _buildSummaryFromTransactions(currentTxs, prevTxs, categoryMap);
});

// Previous Period Summary
final previousPeriodSummaryProvider = Provider<AnalyticsSummary>((ref) {
  final prevTxs = ref.watch(previousPeriodTransactionsProvider);
  final categoryMap = ref.watch(categoryMapProvider);

  return _buildSummaryFromTransactions(prevTxs, [], categoryMap);
});

AnalyticsSummary _buildSummaryFromTransactions(
  List<TransactionEntity> txs,
  List<TransactionEntity> prevTxs,
  Map<String, CategoryEntity> categoryMap,
) {
  int totalIncome = 0;
  int totalExpense = 0;
  final Map<String, int> categoryTotals = {};
  final Map<String, int> categoryCounts = {};

  for (final tx in txs) {
    if (tx.type == TransactionType.income) {
      totalIncome += tx.amountMinor;
    } else if (tx.type == TransactionType.expense) {
      totalExpense += tx.amountMinor;
      categoryTotals[tx.categoryId] = (categoryTotals[tx.categoryId] ?? 0) + tx.amountMinor;
      categoryCounts[tx.categoryId] = (categoryCounts[tx.categoryId] ?? 0) + 1;
    }
  }

  int prevIncome = 0;
  int prevExpense = 0;
  for (final tx in prevTxs) {
    if (tx.type == TransactionType.income) {
      prevIncome += tx.amountMinor;
    } else if (tx.type == TransactionType.expense) {
      prevExpense += tx.amountMinor;
    }
  }

  final netSavings = totalIncome - totalExpense;
  final double savingsRate = totalIncome > 0 ? (netSavings / totalIncome) * 100.0 : 0.0;

  final double expenseChangePct = prevExpense > 0
      ? ((totalExpense - prevExpense) / prevExpense) * 100.0
      : (totalExpense > 0 ? 100.0 : 0.0);

  final double incomeChangePct = prevIncome > 0
      ? ((totalIncome - prevIncome) / prevIncome) * 100.0
      : (totalIncome > 0 ? 100.0 : 0.0);

  // Build top categories list
  final List<CategorySummary> categorySummaries = [];
  categoryTotals.forEach((catId, totalMinor) {
    final cat = categoryMap[catId];
    final pct = totalExpense > 0 ? (totalMinor / totalExpense) * 100.0 : 0.0;
    categorySummaries.add(CategorySummary(
      categoryId: catId,
      categoryName: cat?.name ?? 'Uncategorized',
      icon: cat?.icon ?? 'category',
      color: cat?.color ?? '#607D8B',
      totalMinor: totalMinor,
      percentage: pct,
      transactionCount: categoryCounts[catId] ?? 0,
    ));
  });

  categorySummaries.sort((a, b) => b.totalMinor.compareTo(a.totalMinor));

  return AnalyticsSummary(
    totalIncomeMinor: totalIncome,
    totalExpenseMinor: totalExpense,
    netSavingsMinor: netSavings,
    savingsRate: savingsRate,
    prevTotalIncomeMinor: prevIncome,
    prevTotalExpenseMinor: prevExpense,
    expenseChangePercentage: expenseChangePct,
    incomeChangePercentage: incomeChangePct,
    topCategories: categorySummaries,
    totalTransactions: txs.length,
  );
}

// Financial Feedback Observations
final financialFeedbackProvider = Provider<List<FinancialFeedback>>((ref) {
  final summary = ref.watch(analyticsSummaryProvider);
  final prevSummary = ref.watch(previousPeriodSummaryProvider);
  final feedbackService = ref.watch(financialFeedbackServiceProvider);

  return feedbackService.generateFeedback(summary, prevSummary: prevSummary);
});

// Watch All Firestore Monthly Aggregates
final monthlyAggregatesStreamProvider = StreamProvider<List<MonthlyAggregateEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final repository = ref.watch(aggregateRepositoryProvider);
  return repository.watchAllAggregates(userId: user?.uid);
});

// Monthly Aggregates for last 6 to 12 Months (Fallback to in-memory calculation if Firestore docs not yet populated)
final monthlyHistoryAggregatesProvider = Provider<List<MonthlyAggregateEntity>>((ref) {
  final aggregatesAsync = ref.watch(monthlyAggregatesStreamProvider);
  final transactionsAsync = ref.watch(transactionsStreamProvider);
  final recalculator = ref.watch(aggregateRecalculatorServiceProvider);

  return aggregatesAsync.maybeWhen(
    data: (firestoreAggs) {
      if (firestoreAggs.isNotEmpty) return firestoreAggs;
      // Fallback: compute from transactions in real time
      return transactionsAsync.maybeWhen(
        data: (txs) {
          final map = recalculator.recalculateFromTransactions(txs);
          final list = map.values.toList();
          list.sort((a, b) => a.yearMonth.compareTo(b.yearMonth));
          return list;
        },
        orElse: () => [],
      );
    },
    orElse: () {
      return transactionsAsync.maybeWhen(
        data: (txs) {
          final map = recalculator.recalculateFromTransactions(txs);
          final list = map.values.toList();
          list.sort((a, b) => a.yearMonth.compareTo(b.yearMonth));
          return list;
        },
        orElse: () => [],
      );
    },
  );
});
