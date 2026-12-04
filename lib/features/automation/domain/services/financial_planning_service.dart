import '../../../transaction/domain/entities/transaction_entity.dart';

class FinancialBucketActual {
  final String title;
  final double plannedAmount;
  final double actualAmount;
  final double percentage;

  const FinancialBucketActual({
    required this.title,
    required this.plannedAmount,
    required this.actualAmount,
    required this.percentage,
  });

  double get variance => plannedAmount - actualAmount;
  bool get isExceeded => actualAmount > plannedAmount;
}

class FinancialPlanningService {
  /// Maps category name / ID to 50/30/20 bucket type ('Needs', 'Wants', 'Savings')
  static String mapCategoryToBucket(String categoryName) {
    final lower = categoryName.toLowerCase();
    if (lower.contains('need') ||
        lower.contains('groceries') ||
        lower.contains('utilities') ||
        lower.contains('rent') ||
        lower.contains('health') ||
        lower.contains('transportation') ||
        lower.contains('food')) {
      return 'Needs (50%)';
    } else if (lower.contains('want') ||
        lower.contains('shopping') ||
        lower.contains('entertainment') ||
        lower.contains('dining') ||
        lower.contains('travel')) {
      return 'Wants (30%)';
    } else {
      return 'Savings & Debt (20%)';
    }
  }

  /// Calculates Plan vs Actual for 50/30/20 rule given monthly income and transactions
  static List<FinancialBucketActual> calculatePlanVsActual({
    required double monthlyIncome,
    required List<TransactionEntity> transactions,
  }) {
    final validIncome = monthlyIncome > 0 ? monthlyIncome : 0.0;
    final needsPlanned = validIncome * 0.50;
    final wantsPlanned = validIncome * 0.30;
    final savingsPlanned = validIncome * 0.20;

    double needsActual = 0.0;
    double wantsActual = 0.0;
    double savingsActual = 0.0;

    for (final tx in transactions) {
      if (tx.type.name == 'expense') {
        final amountMajor = tx.amountMinor / 100.0;
        final bucket = mapCategoryToBucket(tx.categoryId);
        if (bucket.contains('Needs')) {
          needsActual += amountMajor;
        } else if (bucket.contains('Wants')) {
          wantsActual += amountMajor;
        } else {
          savingsActual += amountMajor;
        }
      }
    }

    return [
      FinancialBucketActual(
        title: 'Needs (50%)',
        plannedAmount: needsPlanned,
        actualAmount: needsActual,
        percentage: validIncome > 0 ? (needsActual / validIncome) * 100 : 0,
      ),
      FinancialBucketActual(
        title: 'Wants (30%)',
        plannedAmount: wantsPlanned,
        actualAmount: wantsActual,
        percentage: validIncome > 0 ? (wantsActual / validIncome) * 100 : 0,
      ),
      FinancialBucketActual(
        title: 'Savings & Debt (20%)',
        plannedAmount: savingsPlanned,
        actualAmount: savingsActual,
        percentage: validIncome > 0 ? (savingsActual / validIncome) * 100 : 0,
      ),
    ];
  }
}
