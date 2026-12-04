class RepaymentEntity {
  final String id;
  final String debtId;
  final double amount;
  final DateTime date;
  final double principalPortion;
  final double interestPortion;
  final String? note;
  final String? linkedTransactionId;

  const RepaymentEntity({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.date,
    required this.principalPortion,
    required this.interestPortion,
    this.note,
    this.linkedTransactionId,
  });

  RepaymentEntity copyWith({
    String? id,
    String? debtId,
    double? amount,
    DateTime? date,
    double? principalPortion,
    double? interestPortion,
    String? note,
    String? linkedTransactionId,
  }) {
    return RepaymentEntity(
      id: id ?? this.id,
      debtId: debtId ?? this.debtId,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      principalPortion: principalPortion ?? this.principalPortion,
      interestPortion: interestPortion ?? this.interestPortion,
      note: note ?? this.note,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
    );
  }
}
