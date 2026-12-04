import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/firebase/current_uid.dart';
import '../../domain/entities/budget_entity.dart';
import '../../domain/repositories/budget_repository.dart';
import '../models/budget_model.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  final FirebaseFirestore _firestore;

  BudgetRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/budgets';
  }

  @override
  Stream<List<BudgetEntity>> watchBudgets({String? userId}) {
    return _firestore
        .collection(_getCollectionPath(userId))
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => BudgetModel.fromFirestore(doc).toEntity()).toList();
    });
  }

  @override
  Future<List<BudgetEntity>> getBudgets({String? userId}) async {
    final snapshot = await _firestore.collection(_getCollectionPath(userId)).get();
    return snapshot.docs.map((doc) => BudgetModel.fromFirestore(doc).toEntity()).toList();
  }

  @override
  Future<BudgetEntity?> getBudgetById(String id, {String? userId}) async {
    final snapshot = await _firestore.collection(_getCollectionPath(userId)).doc(id).get();
    if (!snapshot.exists) return null;
    return BudgetModel.fromFirestore(snapshot).toEntity();
  }

  @override
  Future<void> createBudget(BudgetEntity budget, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId ?? budget.userId)).doc(budget.id.isNotEmpty ? budget.id : null);
    final model = BudgetModel.fromEntity(budget.copyWith(id: ref.id));
    await ref.set(model.toJson());
  }

  @override
  Future<void> updateBudget(BudgetEntity budget, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId ?? budget.userId)).doc(budget.id);
    final model = BudgetModel.fromEntity(budget);
    await ref.update(model.toJson());
  }

  @override
  Future<void> deleteBudget(String id, {String? userId}) async {
    await _firestore.collection(_getCollectionPath(userId)).doc(id).delete();
  }
}
