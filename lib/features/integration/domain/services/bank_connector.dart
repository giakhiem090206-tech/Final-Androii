import '../../../transaction/domain/entities/transaction_entity.dart';

abstract class BankConnector {
  String get bankName;
  String get bankCode;
  bool get isConnected;

  Future<bool> connect(String accountId, String credentials);
  Future<List<TransactionEntity>> fetchTransactions(String accountId, {DateTime? startDate, DateTime? endDate});
  Future<void> disconnect(String accountId);
}
