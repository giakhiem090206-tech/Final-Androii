class ExpenseSplitEntity {
  final String uid;
  final double amount;
  final double percentage;
  final double shares;

  const ExpenseSplitEntity({
    required this.uid,
    required this.amount,
    this.percentage = 0.0,
    this.shares = 1.0,
  });

  ExpenseSplitEntity copyWith({
    String? uid,
    double? amount,
    double? percentage,
    double? shares,
  }) {
    return ExpenseSplitEntity(
      uid: uid ?? this.uid,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      shares: shares ?? this.shares,
    );
  }
}
