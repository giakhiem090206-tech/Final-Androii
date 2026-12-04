import 'expense_split_entity.dart';

enum SplitMethod { splitEqually, exactAmounts, percentage, shares }

class GroupExpenseEntity {
  final String id;
  final String groupId;
  final String title;
  final double amount;
  final String currency;
  final String paidByUid;
  final DateTime date;
  final SplitMethod splitMethod;
  final List<ExpenseSplitEntity> splits;
  final String category;
  final String? note;
  final String? receiptUrl;

  const GroupExpenseEntity({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amount,
    required this.currency,
    required this.paidByUid,
    required this.date,
    required this.splitMethod,
    required this.splits,
    required this.category,
    this.note,
    this.receiptUrl,
  });

  GroupExpenseEntity copyWith({
    String? id,
    String? groupId,
    String? title,
    double? amount,
    String? currency,
    String? paidByUid,
    DateTime? date,
    SplitMethod? splitMethod,
    List<ExpenseSplitEntity>? splits,
    String? category,
    String? note,
    String? receiptUrl,
  }) {
    return GroupExpenseEntity(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      paidByUid: paidByUid ?? this.paidByUid,
      date: date ?? this.date,
      splitMethod: splitMethod ?? this.splitMethod,
      splits: splits ?? this.splits,
      category: category ?? this.category,
      note: note ?? this.note,
      receiptUrl: receiptUrl ?? this.receiptUrl,
    );
  }
}
