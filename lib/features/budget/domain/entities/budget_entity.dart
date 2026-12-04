import 'budget_period.dart';

class BudgetEntity {
  final String id;
  final String? categoryId; // null = total budget across all categories
  final double limitAmount;
  final String currency;
  final BudgetPeriod period;
  final DateTime startDate;
  final DateTime endDate;
  final bool rolloverUnused;
  final String? userId;

  const BudgetEntity({
    required this.id,
    this.categoryId,
    required this.limitAmount,
    this.currency = 'VND',
    required this.period,
    required this.startDate,
    required this.endDate,
    this.rolloverUnused = false,
    this.userId,
  });

  BudgetEntity copyWith({
    String? id,
    String? categoryId,
    double? limitAmount,
    String? currency,
    BudgetPeriod? period,
    DateTime? startDate,
    DateTime? endDate,
    bool? rolloverUnused,
    String? userId,
  }) {
    return BudgetEntity(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      limitAmount: limitAmount ?? this.limitAmount,
      currency: currency ?? this.currency,
      period: period ?? this.period,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      rolloverUnused: rolloverUnused ?? this.rolloverUnused,
      userId: userId ?? this.userId,
    );
  }
}
