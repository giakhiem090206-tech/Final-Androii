import '../services/budget_calculation_service.dart';
import '../entities/budget_entity.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';

class CalculateSafeToSpendUseCase {
  final BudgetCalculationService _service = BudgetCalculationService();

  double execute({
    required BudgetEntity budget,
    required List<TransactionEntity> transactions,
    double rolloverAmount = 0.0,
    Map<String, double> exchangeRates = const {},
  }) {
    final summary = _service.calculateSummary(
      budget: budget,
      transactions: transactions,
      rolloverAmount: rolloverAmount,
      exchangeRates: exchangeRates,
    );
    return summary.safeToSpendPerDay;
  }
}
