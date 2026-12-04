import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/firebase/current_uid.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../models/transaction_model.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  final FirebaseFirestore _firestore;

  TransactionRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/transactions';
  }

  @override
  Stream<List<TransactionEntity>> watchTransactions({String? userId, bool includeHidden = true}) {
    var query = _firestore.collection(_getCollectionPath(userId)).orderBy('date', descending: true);
    return query.snapshots().map((snapshot) {
      final list = snapshot.docs.map<TransactionEntity>((doc) => TransactionModel.fromFirestore(doc)).toList();
      if (!includeHidden) {
        return list.where((tx) => !tx.isHidden).toList();
      }
      return list;
    });
  }

  @override
  Future<List<TransactionEntity>> getTransactions({String? userId}) async {
    final snapshot = await _firestore
        .collection(_getCollectionPath(userId))
        .orderBy('date', descending: true)
        .get();
    return snapshot.docs.map<TransactionEntity>((doc) => TransactionModel.fromFirestore(doc)).toList();
  }

  // Offline-first (F15): Firestore applies writes to the local cache immediately and only completes
  // the returned Future once the *server* acknowledges. Awaiting it would freeze the UI while offline,
  // so writes are queued and server errors are logged instead of blocking.
  void _queue(Future<void> write) {
    write.catchError((Object e) => debugPrint('Firestore sync error: $e'));
  }

  Map<String, dynamic> _withUpdatedAt(Map<String, dynamic> json) =>
      {...json, 'updatedAt': FieldValue.serverTimestamp()};

  @override
  Future<void> addTransaction(TransactionEntity transaction, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(transaction.id.isNotEmpty ? transaction.id : null);
    final model = TransactionModel.fromEntity(transaction.copyWith(id: ref.id));
    _queue(ref.set(_withUpdatedAt(model.toJson())));
  }

  @override
  Future<void> updateTransaction(TransactionEntity transaction, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(transaction.id);
    final model = TransactionModel.fromEntity(transaction);
    _queue(ref.update(_withUpdatedAt(model.toJson())));
  }

  @override
  Future<void> deleteTransaction(String id, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(id);
    _queue(ref.delete());
  }

  @override
  Future<TransactionEntity?> getLastTransaction({String? userId}) async {
    final snapshot = await _firestore
        .collection(_getCollectionPath(userId))
        .orderBy('date', descending: true)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return TransactionModel.fromFirestore(snapshot.docs.first);
  }
}
