import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/debt_status.dart';
import '../../domain/entities/debt_direction.dart';
import '../../domain/entities/repayment_entity.dart';
import '../../domain/repositories/debt_repository.dart';
import '../models/debt_model.dart';
import '../models/repayment_model.dart';

class DebtRepositoryImpl implements DebtRepository {
  final FirebaseFirestore _firestore;

  DebtRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _debtsRef => _firestore.collection('debts');

  CollectionReference<Map<String, dynamic>> _repaymentsRef(String debtId) =>
      _debtsRef.doc(debtId).collection('repayments');

  @override
  Stream<List<DebtEntity>> watchDebts({String? userId}) {
    // Security rules only allow reading your own debts, so the query must always filter by userId.
    if (userId == null || userId.isEmpty) return Stream.value(const <DebtEntity>[]);
    final query = _debtsRef.where('userId', isEqualTo: userId);
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => DebtModel.fromFirestore(doc).toEntity()).toList();
    });
  }

  @override
  Future<List<DebtEntity>> getDebts({String? userId}) async {
    if (userId == null || userId.isEmpty) return const <DebtEntity>[];
    final snapshot = await _debtsRef.where('userId', isEqualTo: userId).get();
    return snapshot.docs.map((doc) => DebtModel.fromFirestore(doc).toEntity()).toList();
  }

  @override
  Future<DebtEntity?> getDebtById(String id) async {
    final doc = await _debtsRef.doc(id).get();
    if (!doc.exists) return null;
    return DebtModel.fromFirestore(doc).toEntity();
  }

  @override
  Future<void> createDebt(DebtEntity debt) async {
    final model = DebtModel.fromEntity(debt);
    await _debtsRef.doc(model.id).set(model.toJson());
  }

  @override
  Future<void> updateDebt(DebtEntity debt) async {
    final model = DebtModel.fromEntity(debt);
    await _debtsRef.doc(model.id).update(model.toJson());
  }

  @override
  Future<void> deleteDebt(String id) async {
    // Delete repayments subcollection first or batch delete
    final repayments = await _repaymentsRef(id).get();
    final batch = _firestore.batch();
    for (final doc in repayments.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_debtsRef.doc(id));
    await batch.commit();
  }

  @override
  Future<void> recordRepayment(
    RepaymentEntity repayment, {
    bool autoCreateTransaction = false,
    String? categoryId,
  }) async {
    final debtDoc = await _debtsRef.doc(repayment.debtId).get();
    if (!debtDoc.exists) {
      throw Exception('Debt not found');
    }
    final debt = DebtModel.fromFirestore(debtDoc);

    String? linkedTransactionId;
    if (autoCreateTransaction && debt.userId != null) {
      // Write into the user's own ledger so it shows up in Transactions/Reports (and passes the rules).
      final transactionRef =
          _firestore.collection('users').doc(debt.userId).collection('transactions').doc();
      linkedTransactionId = transactionRef.id;

      final isExpense = debt.direction == DebtDirection.borrowed;
      final amountMinor = (repayment.amount * 100).round();

      // Use a real category so reports don't show the repayment as "Uncategorized":
      // paying back a loan -> "Trả nợ" (created on demand); being paid back -> "Thu nhập khác".
      String resolvedCategory = categoryId ?? (isExpense ? 'debt_repayment' : 'other_income');
      if (categoryId == null && isExpense) {
        await _firestore
            .collection('users')
            .doc(debt.userId)
            .collection('categories')
            .doc('debt_repayment')
            .set({
          'id': 'debt_repayment',
          'name': 'Trả nợ',
          'icon': 'payments',
          'color': '#795548',
          'type': 'expense',
          'parentId': null,
          'isArchived': false,
          'isDefault': true,
        }, SetOptions(merge: true));
      }

      await transactionRef.set({
        'id': linkedTransactionId,
        'title': 'Repayment: ${debt.title}',
        'amountMinor': amountMinor,
        'currency': debt.currency,
        'categoryId': resolvedCategory,
        'subcategoryId': null,
        'tagIds': <String>[],
        'isHidden': false,
        'source': 'manual',
        'type': isExpense ? 'expense' : 'income',
        'date': Timestamp.fromDate(repayment.date),
        'note': repayment.note ?? 'Repayment for ${debt.title}',
        'payee': debt.counterparty,
        'userId': debt.userId,
      });
    }

    final finalRepayment = repayment.copyWith(linkedTransactionId: linkedTransactionId);
    final repaymentModel = RepaymentModel.fromEntity(finalRepayment);

    await _repaymentsRef(repayment.debtId).doc(repaymentModel.id).set(repaymentModel.toJson());

    // Update remaining balance and status
    final newBalance = (debt.remainingBalance - repayment.principalPortion).clamp(0.0, double.infinity);
    final newStatus = newBalance <= 0 ? DebtStatus.paidOff : debt.status;

    await _debtsRef.doc(debt.id).update({
      'remainingBalance': newBalance,
      'status': newStatus.toJson(),
    });
  }

  @override
  Stream<List<RepaymentEntity>> watchRepayments(String debtId) {
    return _repaymentsRef(debtId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => RepaymentModel.fromFirestore(doc).toEntity()).toList();
    });
  }

  @override
  Future<List<RepaymentEntity>> getRepayments(String debtId) async {
    final snapshot = await _repaymentsRef(debtId).orderBy('date', descending: true).get();
    return snapshot.docs.map((doc) => RepaymentModel.fromFirestore(doc).toEntity()).toList();
  }

  @override
  Future<void> checkAndUpdateOverdueDebts({String? userId}) async {
    final debts = await getDebts(userId: userId);
    final now = DateTime.now();
    for (final debt in debts) {
      if (debt.status == DebtStatus.active && debt.dueDate.isBefore(now) && debt.remainingBalance > 0) {
        await _debtsRef.doc(debt.id).update({
          'status': DebtStatus.overdue.toJson(),
        });
      }
    }
  }
}
