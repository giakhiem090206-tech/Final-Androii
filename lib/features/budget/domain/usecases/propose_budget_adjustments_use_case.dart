import '../services/budget_calculation_service.dart';

class ProposeBudgetAdjustmentsUseCase {
  final BudgetCalculationService _service = BudgetCalculationService();

  List<String> execute({
    required List<BudgetSummary> summaries,
  }) {
    return _service.proposeAdjustments(summaries: summaries);
  }
}
