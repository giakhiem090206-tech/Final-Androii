import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/debt_direction.dart';
import '../../domain/entities/interest_type.dart';
import '../../domain/entities/debt_status.dart';

class DebtModel extends DebtEntity {
  const DebtModel({
    required super.id,
    required super.title,
    required super.counterparty,
    required super.direction,
    required super.principal,
    super.currency,
    required super.interestRate,
    required super.interestType,
    required super.startDate,
    required super.termMonths,
    required super.dueDate,
    required super.status,
    required super.remainingBalance,
    super.note,
    super.userId,
  });

  factory DebtModel.fromEntity(DebtEntity entity) {
    return DebtModel(
      id: entity.id,
      title: entity.title,
      counterparty: entity.counterparty,
      direction: entity.direction,
      principal: entity.principal,
      currency: entity.currency,
      interestRate: entity.interestRate,
      interestType: entity.interestType,
      startDate: entity.startDate,
      termMonths: entity.termMonths,
      dueDate: entity.dueDate,
      status: entity.status,
      remainingBalance: entity.remainingBalance,
      note: entity.note,
      userId: entity.userId,
    );
  }

  DebtEntity toEntity() {
    return DebtEntity(
      id: id,
      title: title,
      counterparty: counterparty,
      direction: direction,
      principal: principal,
      currency: currency,
      interestRate: interestRate,
      interestType: interestType,
      startDate: startDate,
      termMonths: termMonths,
      dueDate: dueDate,
      status: status,
      remainingBalance: remainingBalance,
      note: note,
      userId: userId,
    );
  }

  factory DebtModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return DebtModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      counterparty: json['counterparty'] as String? ?? '',
      direction: DebtDirection.fromJson(json['direction'] as String? ?? 'borrowed'),
      principal: (json['principal'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'VND',
      interestRate: (json['interestRate'] as num?)?.toDouble() ?? 0.0,
      interestType: InterestType.fromJson(json['interestType'] as String? ?? 'none'),
      startDate: parseDate(json['startDate']),
      termMonths: json['termMonths'] as int? ?? 1,
      dueDate: parseDate(json['dueDate']),
      status: DebtStatus.fromJson(json['status'] as String? ?? 'active'),
      remainingBalance: (json['remainingBalance'] as num?)?.toDouble() ?? 0.0,
      note: json['note'] as String?,
      userId: json['userId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'counterparty': counterparty,
      'direction': direction.toJson(),
      'principal': principal,
      'currency': currency,
      'interestRate': interestRate,
      'interestType': interestType.toJson(),
      'startDate': Timestamp.fromDate(startDate),
      'termMonths': termMonths,
      'dueDate': Timestamp.fromDate(dueDate),
      'status': status.toJson(),
      'remainingBalance': remainingBalance,
      'note': note,
      'userId': userId,
    };
  }

  factory DebtModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return DebtModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
