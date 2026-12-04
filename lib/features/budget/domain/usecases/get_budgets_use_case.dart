import '../entities/budget_entity.dart';
import '../repositories/budget_repository.dart';

class GetBudgetsUseCase {
  final BudgetRepository repository;

  GetBudgetsUseCase(this.repository);

  Stream<List<BudgetEntity>> watch({String? userId}) {
    return repository.watchBudgets(userId: userId);
  }

  Future<List<BudgetEntity>> execute({String? userId}) async {
    return repository.getBudgets(userId: userId);
  }
}
