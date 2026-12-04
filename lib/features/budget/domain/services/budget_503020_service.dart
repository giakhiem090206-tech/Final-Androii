import '../entities/budget_entity.dart';
import '../entities/budget_period.dart';

class FiftyThirtyTwentyPlan {
  final double monthlyIncome;
  final double needsAmount; // 50%
  final double wantsAmount; // 30%
  final double savingsAmount; // 20%

  const FiftyThirtyTwentyPlan({
    required this.monthlyIncome,
    required this.needsAmount,
    required this.wantsAmount,
    required this.savingsAmount,
  });

  factory FiftyThirtyTwentyPlan.fromIncome(double monthlyIncome) {
    final validIncome = monthlyIncome > 0 ? monthlyIncome : 0.0;
    return FiftyThirtyTwentyPlan(
      monthlyIncome: validIncome,
      needsAmount: validIncome * 0.50,
      wantsAmount: validIncome * 0.30,
      savingsAmount: validIncome * 0.20,
    );
  }

  List<BudgetEntity> createBudgets({
    required String currency,
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    return [
      BudgetEntity(
        id: '',
        categoryId: 'Needs (50%)',
        limitAmount: needsAmount,
        currency: currency,
        period: BudgetPeriod.monthly,
        startDate: startDate,
        endDate: endDate,
        rolloverUnused: false,
        userId: userId,
      ),
      BudgetEntity(
        id: '',
        categoryId: 'Wants (30%)',
        limitAmount: wantsAmount,
        currency: currency,
        period: BudgetPeriod.monthly,
        startDate: startDate,
        endDate: endDate,
        rolloverUnused: false,
        userId: userId,
      ),
      BudgetEntity(
        id: '',
        categoryId: 'Savings & Debt (20%)',
        limitAmount: savingsAmount,
        currency: currency,
        period: BudgetPeriod.monthly,
        startDate: startDate,
        endDate: endDate,
        rolloverUnused: false,
        userId: userId,
      ),
    ];
  }
}
