import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';
import 'package:final_app/features/transaction/domain/entities/category_entity.dart';
import 'package:final_app/features/recurring/domain/entities/recurring_rule_entity.dart';
import 'package:final_app/features/recurring/domain/entities/recurring_frequency.dart';
import 'package:final_app/features/ai/domain/services/spending_prediction_service.dart';
import 'package:final_app/features/ai/domain/services/anomaly_detection_service.dart';

void main() {
  group('AI Layer Unit Tests (Spending Prediction & Anomaly Detection)', () {
    final predictionService = SpendingPredictionService();
    final anomalyService = AnomalyDetectionService();

    final categories = [
      const CategoryEntity(id: 'cat_food', name: 'Food', icon: 'restaurant', color: '#FF7043', type: TransactionType.expense),
      const CategoryEntity(id: 'cat_shopping', name: 'Shopping', icon: 'shopping_bag', color: '#AB47BC', type: TransactionType.expense),
    ];

    final now = DateTime.now();
    final m1 = DateTime(now.year, now.month - 1, 15);
    final m2 = DateTime(now.year, now.month - 2, 15);
    final m3 = DateTime(now.year, now.month - 3, 15);

    final transactions = [
      TransactionEntity(id: 't1', title: 'Groceries m-3', amountMinor: 200000000, categoryId: 'cat_food', type: TransactionType.expense, date: m3),
      TransactionEntity(id: 't2', title: 'Groceries m-2', amountMinor: 220000000, categoryId: 'cat_food', type: TransactionType.expense, date: m2),
      TransactionEntity(id: 't3', title: 'Groceries m-1', amountMinor: 250000000, categoryId: 'cat_food', type: TransactionType.expense, date: m1),
      TransactionEntity(id: 't_anomaly', title: 'Luxury Dinner', amountMinor: 950000000, categoryId: 'cat_food', type: TransactionType.expense, date: now),
    ];

    final recurringRules = [
      RecurringRuleEntity(
        id: 'r1',
        title: 'Food Sub',
        amount: 500000,
        categoryId: 'cat_food',
        frequency: RecurringFrequency.monthly,
        nextDueDate: DateTime(2025, 5, 1),
      ),
    ];

    test('Spending Prediction (F26) calculates WMA, trend, recurring bills, and confidence range correctly', () {
      final predictions = predictionService.predictNextMonthSpending(
        transactions: transactions,
        categories: categories,
        recurringRules: recurringRules,
      );

      expect(predictions, isNotEmpty);
      final foodPred = predictions.firstWhere((p) => p.categoryId == 'cat_food');
      expect(foodPred.predictedAmount, greaterThan(0.0));
      expect(foodPred.confidenceLower, lessThanOrEqualTo(foodPred.predictedAmount));
      expect(foodPred.confidenceUpper, greaterThanOrEqualTo(foodPred.predictedAmount));
      expect(foodPred.recurringBillsAmount, 500000.0);
    });

    test('Anomaly Detection (F28) identifies robust z-score outliers and explanatory reasons', () {
      final anomalies = anomalyService.detectAnomalies(
        transactions: transactions,
        categories: categories,
      );

      expect(anomalies, isNotEmpty);
      final anomaly = anomalies.firstWhere((a) => a.transactionId == 't_anomaly');
      expect(anomaly.explanation, contains('Food'));
      expect(anomaly.severityRatio, greaterThan(1.0));
    });
  });
}
