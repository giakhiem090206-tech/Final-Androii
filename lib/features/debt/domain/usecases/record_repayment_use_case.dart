import '../entities/repayment_entity.dart';
import '../repositories/debt_repository.dart';

class RecordRepaymentUseCase {
  final DebtRepository repository;

  RecordRepaymentUseCase(this.repository);

  Future<void> call(RepaymentEntity repayment, {bool autoCreateTransaction = false, String? categoryId}) async {
    await repository.recordRepayment(
      repayment,
      autoCreateTransaction: autoCreateTransaction,
      categoryId: categoryId,
    );
  }
}
