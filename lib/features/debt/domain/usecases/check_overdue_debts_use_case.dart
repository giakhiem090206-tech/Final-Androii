import '../repositories/debt_repository.dart';

class CheckOverdueDebtsUseCase {
  final DebtRepository repository;

  CheckOverdueDebtsUseCase(this.repository);

  Future<void> call({String? userId}) async {
    await repository.checkAndUpdateOverdueDebts(userId: userId);
  }
}
