import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/shared_family_budget_entity.dart';

class SharedFamilyBudgetModel extends SharedFamilyBudgetEntity {
  const SharedFamilyBudgetModel({
    required super.id,
    required super.groupId,
    required super.categoryId,
    required super.categoryName,
    required super.limitAmount,
    required super.currency,
    required super.period,
    required super.spentAmount,
  });

  factory SharedFamilyBudgetModel.fromEntity(SharedFamilyBudgetEntity entity) {
    return SharedFamilyBudgetModel(
      id: entity.id,
      groupId: entity.groupId,
      categoryId: entity.categoryId,
      categoryName: entity.categoryName,
      limitAmount: entity.limitAmount,
      currency: entity.currency,
      period: entity.period,
      spentAmount: entity.spentAmount,
    );
  }

  factory SharedFamilyBudgetModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return SharedFamilyBudgetModel(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      categoryId: data['categoryId'] ?? '',
      categoryName: data['categoryName'] ?? '',
      limitAmount: (data['limitAmount'] as num?)?.toDouble() ?? 0.0,
      currency: data['currency'] ?? 'VND',
      period: data['period'] ?? 'monthly',
      spentAmount: (data['spentAmount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'limitAmount': limitAmount,
      'currency': currency,
      'period': period,
      'spentAmount': spentAmount,
    };
  }
}
