import '../entities/budget_entity.dart';
import '../repositories/budget_repository.dart';

class CreateBudgetUseCase {
  final BudgetRepository repository;

  CreateBudgetUseCase(this.repository);

  Future<void> execute(BudgetEntity budget) async {
    await repository.createBudget(budget);
  }
}
