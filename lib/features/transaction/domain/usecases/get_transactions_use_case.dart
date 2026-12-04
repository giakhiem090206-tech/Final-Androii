import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

class GetTransactionsUseCase {
  final TransactionRepository _repository;

  GetTransactionsUseCase(this._repository);

  Stream<List<TransactionEntity>> watch({String? userId, bool includeHidden = true}) {
    return _repository.watchTransactions(userId: userId, includeHidden: includeHidden);
  }

  Future<List<TransactionEntity>> call({String? userId}) {
    return _repository.getTransactions(userId: userId);
  }
}
