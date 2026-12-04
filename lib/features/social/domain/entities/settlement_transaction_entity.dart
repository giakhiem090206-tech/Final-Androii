class SettlementTransactionEntity {
  final String id;
  final String groupId;
  final String payerUid;
  final String payeeUid;
  final double amount;
  final String currency;
  final DateTime date;
  final String? note;

  const SettlementTransactionEntity({
    required this.id,
    required this.groupId,
    required this.payerUid,
    required this.payeeUid,
    required this.amount,
    required this.currency,
    required this.date,
    this.note,
  });
}
