import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/firebase/current_uid.dart';
import '../../domain/entities/monthly_aggregate_entity.dart';
import '../../domain/repositories/aggregate_repository.dart';
import '../models/monthly_aggregate_model.dart';

class AggregateRepositoryImpl implements AggregateRepository {
  final FirebaseFirestore _firestore;

  AggregateRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _getCollectionPath(String? userId) {
    return 'users/${requireUid(userId)}/aggregates';
  }

  @override
  Future<MonthlyAggregateEntity?> getMonthlyAggregate(String yearMonth, {String? userId}) async {
    final doc = await _firestore.collection(_getCollectionPath(userId)).doc(yearMonth).get();
    if (!doc.exists) return null;
    return MonthlyAggregateModel.fromFirestore(doc);
  }

  @override
  Stream<MonthlyAggregateEntity?> watchMonthlyAggregate(String yearMonth, {String? userId}) {
    return _firestore.collection(_getCollectionPath(userId)).doc(yearMonth).snapshots().map((doc) {
      if (!doc.exists) return null;
      return MonthlyAggregateModel.fromFirestore(doc);
    });
  }

  @override
  Future<List<MonthlyAggregateEntity>> getAggregatesRange(List<String> yearMonths, {String? userId}) async {
    if (yearMonths.isEmpty) return [];
    final results = <MonthlyAggregateEntity>[];
    for (final ym in yearMonths) {
      final agg = await getMonthlyAggregate(ym, userId: userId);
      if (agg != null) {
        results.add(agg);
      }
    }
    return results;
  }

  @override
  Stream<List<MonthlyAggregateEntity>> watchAllAggregates({String? userId}) {
    return _firestore
        .collection(_getCollectionPath(userId))
        .orderBy('yearMonth', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map<MonthlyAggregateEntity>((doc) => MonthlyAggregateModel.fromFirestore(doc)).toList();
    });
  }

  @override
  Future<void> saveMonthlyAggregate(MonthlyAggregateEntity aggregate, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(aggregate.yearMonth);
    final model = MonthlyAggregateModel.fromEntity(aggregate);
    await ref.set(model.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteMonthlyAggregate(String yearMonth, {String? userId}) async {
    final ref = _firestore.collection(_getCollectionPath(userId)).doc(yearMonth);
    await ref.delete();
  }
}
