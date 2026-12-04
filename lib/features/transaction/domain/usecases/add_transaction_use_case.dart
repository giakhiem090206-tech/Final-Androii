import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

class AddTransactionUseCase {
  final TransactionRepository _repository;

  AddTransactionUseCase(this._repository);

  Future<void> call(TransactionEntity transaction, {String? userId}) async {
    await _repository.addTransaction(transaction, userId: userId);
  }
}
