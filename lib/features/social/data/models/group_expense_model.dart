import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/expense_split_entity.dart';
import '../../domain/entities/group_expense_entity.dart';
import 'expense_split_model.dart';

class GroupExpenseModel extends GroupExpenseEntity {
  const GroupExpenseModel({
    required super.id,
    required super.groupId,
    required super.title,
    required super.amount,
    required super.currency,
    required super.paidByUid,
    required super.date,
    required super.splitMethod,
    required super.splits,
    required super.category,
    super.note,
    super.receiptUrl,
  });

  factory GroupExpenseModel.fromEntity(GroupExpenseEntity entity) {
    return GroupExpenseModel(
      id: entity.id,
      groupId: entity.groupId,
      title: entity.title,
      amount: entity.amount,
      currency: entity.currency,
      paidByUid: entity.paidByUid,
      date: entity.date,
      splitMethod: entity.splitMethod,
      splits: entity.splits.map<ExpenseSplitEntity>((s) => ExpenseSplitModel.fromEntity(s)).toList(),
      category: entity.category,
      note: entity.note,
      receiptUrl: entity.receiptUrl,
    );
  }

  factory GroupExpenseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final splitsList = (data['splits'] as List<dynamic>? ?? [])
        .map<ExpenseSplitEntity>((s) => ExpenseSplitModel.fromMap(s as Map<String, dynamic>))
        .toList();

    SplitMethod method = SplitMethod.splitEqually;
    final mStr = data['splitMethod'] as String? ?? 'splitEqually';
    if (mStr == 'exactAmounts') method = SplitMethod.exactAmounts;
    if (mStr == 'percentage') method = SplitMethod.percentage;
    if (mStr == 'shares') method = SplitMethod.shares;

    return GroupExpenseModel(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      title: data['title'] ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      currency: data['currency'] ?? 'VND',
      paidByUid: data['paidByUid'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      splitMethod: method,
      splits: splitsList,
      category: data['category'] ?? 'General',
      note: data['note'],
      receiptUrl: data['receiptUrl'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'title': title,
      'amount': amount,
      'currency': currency,
      'paidByUid': paidByUid,
      'date': Timestamp.fromDate(date),
      'splitMethod': splitMethod.name,
      'splits': splits.map((s) => (s as ExpenseSplitModel).toMap()).toList(),
      'category': category,
      'note': note,
      'receiptUrl': receiptUrl,
    };
  }
}
