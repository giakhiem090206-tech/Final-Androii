import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/budget_entity.dart';
import '../../domain/entities/budget_period.dart';

class BudgetModel extends BudgetEntity {
  const BudgetModel({
    required super.id,
    super.categoryId,
    required super.limitAmount,
    super.currency,
    required super.period,
    required super.startDate,
    required super.endDate,
    super.rolloverUnused,
    super.userId,
  });

  factory BudgetModel.fromEntity(BudgetEntity entity) {
    return BudgetModel(
      id: entity.id,
      categoryId: entity.categoryId,
      limitAmount: entity.limitAmount,
      currency: entity.currency,
      period: entity.period,
      startDate: entity.startDate,
      endDate: entity.endDate,
      rolloverUnused: entity.rolloverUnused,
      userId: entity.userId,
    );
  }

  BudgetEntity toEntity() {
    return BudgetEntity(
      id: id,
      categoryId: categoryId,
      limitAmount: limitAmount,
      currency: currency,
      period: period,
      startDate: startDate,
      endDate: endDate,
      rolloverUnused: rolloverUnused,
      userId: userId,
    );
  }

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return BudgetModel(
      id: json['id'] as String? ?? '',
      categoryId: json['categoryId'] as String?,
      limitAmount: (json['limitAmount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'VND',
      period: BudgetPeriod.fromJson(json['period'] as String? ?? 'monthly'),
      startDate: parseDate(json['startDate']),
      endDate: parseDate(json['endDate']),
      rolloverUnused: json['rolloverUnused'] as bool? ?? false,
      userId: json['userId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'limitAmount': limitAmount,
      'currency': currency,
      'period': period.toJson(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'rolloverUnused': rolloverUnused,
      'userId': userId,
    };
  }

  factory BudgetModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return BudgetModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
