import '../../domain/entities/expense_split_entity.dart';

class ExpenseSplitModel extends ExpenseSplitEntity {
  const ExpenseSplitModel({
    required super.uid,
    required super.amount,
    super.percentage,
    super.shares,
  });

  factory ExpenseSplitModel.fromEntity(ExpenseSplitEntity entity) {
    return ExpenseSplitModel(
      uid: entity.uid,
      amount: entity.amount,
      percentage: entity.percentage,
      shares: entity.shares,
    );
  }

  factory ExpenseSplitModel.fromMap(Map<String, dynamic> map) {
    return ExpenseSplitModel(
      uid: map['uid'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (map['percentage'] as num?)?.toDouble() ?? 0.0,
      shares: (map['shares'] as num?)?.toDouble() ?? 1.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'amount': amount,
      'percentage': percentage,
      'shares': shares,
    };
  }
}
