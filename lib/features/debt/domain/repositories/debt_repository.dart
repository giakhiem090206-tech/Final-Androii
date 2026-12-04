import '../entities/debt_entity.dart';
import '../entities/repayment_entity.dart';

abstract class DebtRepository {
  Stream<List<DebtEntity>> watchDebts({String? userId});
  Future<List<DebtEntity>> getDebts({String? userId});
  Future<DebtEntity?> getDebtById(String id);
  Future<void> createDebt(DebtEntity debt);
  Future<void> updateDebt(DebtEntity debt);
  Future<void> deleteDebt(String id);
  Future<void> recordRepayment(RepaymentEntity repayment, {bool autoCreateTransaction = false, String? categoryId});
  Stream<List<RepaymentEntity>> watchRepayments(String debtId);
  Future<List<RepaymentEntity>> getRepayments(String debtId);
  Future<void> checkAndUpdateOverdueDebts({String? userId});
}
