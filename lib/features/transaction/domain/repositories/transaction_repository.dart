import '../entities/transaction_entity.dart';

abstract class TransactionRepository {
  Stream<List<TransactionEntity>> watchTransactions({String? userId, bool includeHidden = true});
  Future<List<TransactionEntity>> getTransactions({String? userId});
  Future<void> addTransaction(TransactionEntity transaction, {String? userId});
  Future<void> updateTransaction(TransactionEntity transaction, {String? userId});
  Future<void> deleteTransaction(String id, {String? userId});
  Future<TransactionEntity?> getLastTransaction({String? userId});
}
