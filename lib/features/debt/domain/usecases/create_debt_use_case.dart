import '../entities/debt_entity.dart';
import '../repositories/debt_repository.dart';

class CreateDebtUseCase {
  final DebtRepository repository;

  CreateDebtUseCase(this.repository);

  Future<void> call(DebtEntity debt) async {
    await repository.createDebt(debt);
  }
}
