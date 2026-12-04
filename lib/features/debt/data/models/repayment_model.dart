import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/repayment_entity.dart';

class RepaymentModel extends RepaymentEntity {
  const RepaymentModel({
    required super.id,
    required super.debtId,
    required super.amount,
    required super.date,
    required super.principalPortion,
    required super.interestPortion,
    super.note,
    super.linkedTransactionId,
  });

  factory RepaymentModel.fromEntity(RepaymentEntity entity) {
    return RepaymentModel(
      id: entity.id,
      debtId: entity.debtId,
      amount: entity.amount,
      date: entity.date,
      principalPortion: entity.principalPortion,
      interestPortion: entity.interestPortion,
      note: entity.note,
      linkedTransactionId: entity.linkedTransactionId,
    );
  }

  RepaymentEntity toEntity() {
    return RepaymentEntity(
      id: id,
      debtId: debtId,
      amount: amount,
      date: date,
      principalPortion: principalPortion,
      interestPortion: interestPortion,
      note: note,
      linkedTransactionId: linkedTransactionId,
    );
  }

  factory RepaymentModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return RepaymentModel(
      id: json['id'] as String? ?? '',
      debtId: json['debtId'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: parseDate(json['date']),
      principalPortion: (json['principalPortion'] as num?)?.toDouble() ?? 0.0,
      interestPortion: (json['interestPortion'] as num?)?.toDouble() ?? 0.0,
      note: json['note'] as String?,
      linkedTransactionId: json['linkedTransactionId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'debtId': debtId,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'principalPortion': principalPortion,
      'interestPortion': interestPortion,
      'note': note,
      'linkedTransactionId': linkedTransactionId,
    };
  }

  factory RepaymentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return RepaymentModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
