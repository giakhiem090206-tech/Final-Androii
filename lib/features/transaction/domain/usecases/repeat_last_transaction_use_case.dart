import '../entities/transaction_entity.dart';
import '../repositories/transaction_repository.dart';

class RepeatLastTransactionUseCase {
  final TransactionRepository _repository;

  RepeatLastTransactionUseCase(this._repository);

  Future<TransactionEntity?> call({String? userId}) async {
    final lastTx = await _repository.getLastTransaction(userId: userId);
    if (lastTx == null) return null;

    // Create a new transaction instance based on last transaction with current date and new ID
    final repeatedTx = lastTx.copyWith(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: DateTime.now(),
    );

    await _repository.addTransaction(repeatedTx, userId: userId);
    return repeatedTx;
  }
}
