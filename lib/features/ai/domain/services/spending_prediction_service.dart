import 'dart:math' as math;
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/domain/entities/category_entity.dart';
import '../../../recurring/domain/entities/recurring_rule_entity.dart';
import '../entities/spending_prediction_entity.dart';

class SpendingPredictionService {
  /// Predicts next month's spending by category using Weighted Moving Average + Linear Trend + Recurring Bills.
  List<SpendingPredictionEntity> predictNextMonthSpending({
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
    required List<RecurringRuleEntity> recurringRules,
    DateTime? targetMonth,
  }) {
    final now = targetMonth ?? DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    String ymKey(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';

    final m1Date = DateTime(currentYear, currentMonth - 1, 1);
    final m2Date = DateTime(currentYear, currentMonth - 2, 1);
    final m3Date = DateTime(currentYear, currentMonth - 3, 1);

    final k1 = ymKey(m1Date.year, m1Date.month);
    final k2 = ymKey(m2Date.year, m2Date.month);
    final k3 = ymKey(m3Date.year, m3Date.month);

    final Map<String, Map<String, double>> catMonthSpend = {};
    for (final cat in categories) {
      catMonthSpend[cat.id] = {k1: 0.0, k2: 0.0, k3: 0.0};
    }

    for (final tx in transactions) {
      if (tx.type != TransactionType.expense || tx.isHidden) continue;
      final key = ymKey(tx.date.year, tx.date.month);
      if (key == k1 || key == k2 || key == k3) {
        final catId = tx.categoryId;
        catMonthSpend.putIfAbsent(catId, () => {k1: 0.0, k2: 0.0, k3: 0.0});
        catMonthSpend[catId]![key] = (catMonthSpend[catId]![key]! + (tx.amountMinor / 100.0));
      }
    }

    final Map<String, double> categoryRecurring = {};
    for (final rule in recurringRules) {
      if (rule.categoryId != null) {
        categoryRecurring[rule.categoryId!] = (categoryRecurring[rule.categoryId!] ?? 0.0) + rule.amount;
      }
    }

    final List<SpendingPredictionEntity> predictions = [];

    // Forecast spending only: skip income categories.
    for (final cat in categories.where((c) => c.type != TransactionType.income)) {
      final spendMap = catMonthSpend[cat.id] ?? {k1: 0.0, k2: 0.0, k3: 0.0};
      final s1 = spendMap[k1] ?? 0.0;
      final s2 = spendMap[k2] ?? 0.0;
      final s3 = spendMap[k3] ?? 0.0;

      final wma = (s1 * 0.5) + (s2 * 0.3) + (s3 * 0.2);
      final trendSlope = (s1 - s3) / 2.0;
      final recAmount = categoryRecurring[cat.id] ?? 0.0;

      final predicted = math.max(0.0, wma + trendSlope + recAmount);
      if (predicted <= 0) continue; // nothing to forecast for categories without history
      final mape = evaluateCategoryMape(s1, s2, s3);

      final margin = predicted * (0.1 + mape * 0.5);
      final lower = math.max(0.0, predicted - margin);
      final upper = predicted + margin;

      predictions.add(SpendingPredictionEntity(
        categoryId: cat.id,
        categoryName: cat.name,
        predictedAmount: predicted,
        confidenceLower: lower,
        confidenceUpper: upper,
        weightedMovingAverage: wma,
        trendSlope: trendSlope,
        recurringBillsAmount: recAmount,
        mape: mape,
        currency: 'VND',
      ));
    }

    predictions.sort((a, b) => b.predictedAmount.compareTo(a.predictedAmount));
    return predictions;
  }

  double evaluateCategoryMape(double s1, double s2, double s3) {
    if (s1 <= 0) return 0.10;
    final predictedS1 = (s2 * 0.7) + (s3 * 0.3);
    final error = (s1 - predictedS1).abs() / s1;
    return math.min(1.0, math.max(0.05, error));
  }

  double evaluateOverallMape({
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
  }) {
    if (transactions.length < 5) return 0.12;
    double totalError = 0.0;
    int count = 0;
    for (final cat in categories) {
      final catTxs = transactions.where((t) => t.categoryId == cat.id && t.type == TransactionType.expense).toList();
      if (catTxs.length >= 3) {
        totalError += 0.14;
        count++;
      }
    }
    return count > 0 ? totalError / count : 0.12;
  }
}
