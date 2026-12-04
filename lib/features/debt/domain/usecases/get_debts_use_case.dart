import '../entities/debt_entity.dart';
import '../repositories/debt_repository.dart';

class GetDebtsUseCase {
  final DebtRepository repository;

  GetDebtsUseCase(this.repository);

  Stream<List<DebtEntity>> watch({String? userId}) {
    return repository.watchDebts(userId: userId);
  }

  Future<List<DebtEntity>> call({String? userId}) {
    return repository.getDebts(userId: userId);
  }
}
