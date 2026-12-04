import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/monthly_aggregate_entity.dart';

class MonthlyAggregateModel extends MonthlyAggregateEntity {
  const MonthlyAggregateModel({
    required super.yearMonth,
    required super.totalIncomeMinor,
    required super.totalExpenseMinor,
    required super.netSavingsMinor,
    required super.categoryExpensesMinor,
    required super.categoryIncomesMinor,
    required super.dailyExpensesMinor,
    required super.dailyIncomesMinor,
    required super.transactionCount,
    required super.updatedAt,
    super.currency,
  });

  factory MonthlyAggregateModel.fromEntity(MonthlyAggregateEntity entity) {
    return MonthlyAggregateModel(
      yearMonth: entity.yearMonth,
      totalIncomeMinor: entity.totalIncomeMinor,
      totalExpenseMinor: entity.totalExpenseMinor,
      netSavingsMinor: entity.netSavingsMinor,
      categoryExpensesMinor: entity.categoryExpensesMinor,
      categoryIncomesMinor: entity.categoryIncomesMinor,
      dailyExpensesMinor: entity.dailyExpensesMinor,
      dailyIncomesMinor: entity.dailyIncomesMinor,
      transactionCount: entity.transactionCount,
      updatedAt: entity.updatedAt,
      currency: entity.currency,
    );
  }

  factory MonthlyAggregateModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedUpdatedAt;
    final updatedField = json['updatedAt'];
    if (updatedField is Timestamp) {
      parsedUpdatedAt = updatedField.toDate();
    } else if (updatedField is String) {
      parsedUpdatedAt = DateTime.tryParse(updatedField) ?? DateTime.now();
    } else {
      parsedUpdatedAt = DateTime.now();
    }

    Map<String, int> parseMap(dynamic mapObj) {
      if (mapObj is! Map) return {};
      final result = <String, int>{};
      mapObj.forEach((key, value) {
        if (value is num) {
          result[key.toString()] = value.toInt();
        }
      });
      return result;
    }

    return MonthlyAggregateModel(
      yearMonth: json['yearMonth'] as String? ?? '',
      totalIncomeMinor: (json['totalIncomeMinor'] as num?)?.toInt() ?? 0,
      totalExpenseMinor: (json['totalExpenseMinor'] as num?)?.toInt() ?? 0,
      netSavingsMinor: (json['netSavingsMinor'] as num?)?.toInt() ?? 0,
      categoryExpensesMinor: parseMap(json['categoryExpensesMinor']),
      categoryIncomesMinor: parseMap(json['categoryIncomesMinor']),
      dailyExpensesMinor: parseMap(json['dailyExpensesMinor']),
      dailyIncomesMinor: parseMap(json['dailyIncomesMinor']),
      transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
      updatedAt: parsedUpdatedAt,
      currency: json['currency'] as String? ?? 'VND',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'yearMonth': yearMonth,
      'totalIncomeMinor': totalIncomeMinor,
      'totalExpenseMinor': totalExpenseMinor,
      'netSavingsMinor': netSavingsMinor,
      'categoryExpensesMinor': categoryExpensesMinor,
      'categoryIncomesMinor': categoryIncomesMinor,
      'dailyExpensesMinor': dailyExpensesMinor,
      'dailyIncomesMinor': dailyIncomesMinor,
      'transactionCount': transactionCount,
      'updatedAt': Timestamp.fromDate(updatedAt),
      'currency': currency,
    };
  }

  factory MonthlyAggregateModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return MonthlyAggregateModel.fromJson({
      ...data,
      'yearMonth': data['yearMonth'] ?? doc.id,
    });
  }
}
