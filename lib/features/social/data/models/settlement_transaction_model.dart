import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/settlement_transaction_entity.dart';

class SettlementTransactionModel extends SettlementTransactionEntity {
  const SettlementTransactionModel({
    required super.id,
    required super.groupId,
    required super.payerUid,
    required super.payeeUid,
    required super.amount,
    required super.currency,
    required super.date,
    super.note,
  });

  factory SettlementTransactionModel.fromEntity(SettlementTransactionEntity entity) {
    return SettlementTransactionModel(
      id: entity.id,
      groupId: entity.groupId,
      payerUid: entity.payerUid,
      payeeUid: entity.payeeUid,
      amount: entity.amount,
      currency: entity.currency,
      date: entity.date,
      note: entity.note,
    );
  }

  factory SettlementTransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return SettlementTransactionModel(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      payerUid: data['payerUid'] ?? '',
      payeeUid: data['payeeUid'] ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      currency: data['currency'] ?? 'VND',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      note: data['note'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'payerUid': payerUid,
      'payeeUid': payeeUid,
      'amount': amount,
      'currency': currency,
      'date': Timestamp.fromDate(date),
      'note': note,
    };
  }
}
