import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/firebase/current_uid.dart';
import '../../domain/entities/recurring_rule_entity.dart';
import '../../domain/repositories/recurring_repository.dart';
import '../models/recurring_rule_model.dart';
import '../../../transaction/data/models/transaction_model.dart';
import '../../../transaction/domain/entities/transaction_type.dart';

class RecurringRepositoryImpl implements RecurringRepository {
  final FirebaseFirestore _firestore;

  RecurringRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/recurring_rules';
  }

  String _getTransactionCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/transactions';
  }

  @override
  Stream<List<RecurringRuleEntity>> watchRecurringRules({String? userId}) {
    return _firestore
        .collection(_getCollectionPath(userId))
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => RecurringRuleModel.fromFirestore(doc).toEntity()).toList();
    });
  }

  @override
  Future<List<RecurringRuleEntity>> getRecurringRules({String? userId}) async {
    final snapshot = await _firestore.collection(_getCollectionPath(userId)).get();
    return snapshot.docs.map((doc) => RecurringRuleModel.fromFirestore(doc).toEntity()).toList();
  }

  @override
  Future<RecurringRuleEntity?> getRecurringRuleById(String id, {String? userId}) async {
    final snapshot = await _firestore.collection(_getCollectionPath(userId)).doc(id).get();
    if (!snapshot.exists) return null;
    return RecurringRuleModel.fromFirestore(snapshot).toEntity();
  }

  @override
  Future<void> createRecurringRule(RecurringRuleEntity rule, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(rule.id.isNotEmpty ? rule.id : null);
    final model = RecurringRuleModel.fromEntity(rule.copyWith(id: ref.id));
    await ref.set(model.toJson());
  }

  @override
  Future<void> updateRecurringRule(RecurringRuleEntity rule, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(rule.id);
    final model = RecurringRuleModel.fromEntity(rule);
    await ref.update(model.toJson());
  }

  @override
  Future<void> deleteRecurringRule(String id, {String? userId}) async {
    await _firestore.collection(_getCollectionPath(userId)).doc(id).delete();
  }

  @override
  Future<void> markAsPaid(String id, {String? userId}) async {
    final rule = await getRecurringRuleById(id, userId: userId);
    if (rule == null) return;

    final now = DateTime.now();
    final nextDate = rule.computeNextDueDateAfterPayment();

    final updated = rule.copyWith(
      nextDueDate: nextDate,
      isPaid: true,
      lastProcessedDate: now,
    );

    await updateRecurringRule(updated, userId: userId);

    if (rule.autoCreateTransaction) {
      final txRef = _firestore.collection(_getTransactionCollectionPath(userId)).doc();
      final txModel = TransactionModel(
        id: txRef.id,
        title: rule.title,
        amountMinor: (rule.amount * 100).toInt(),
        currency: rule.currency,
        type: TransactionType.expense,
        categoryId: rule.categoryId ?? 'Bills',
        note: 'Recurring bill: ${rule.title}',
        date: now,
        isHidden: false,
      );
      await txRef.set(txModel.toJson());
    }
  }
}
