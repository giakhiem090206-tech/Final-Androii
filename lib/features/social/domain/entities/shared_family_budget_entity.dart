class SharedFamilyBudgetEntity {
  final String id;
  final String groupId;
  final String categoryId;
  final String categoryName;
  final double limitAmount;
  final String currency;
  final String period;
  final double spentAmount;

  const SharedFamilyBudgetEntity({
    required this.id,
    required this.groupId,
    required this.categoryId,
    required this.categoryName,
    required this.limitAmount,
    required this.currency,
    required this.period,
    required this.spentAmount,
  });

  SharedFamilyBudgetEntity copyWith({
    String? id,
    String? groupId,
    String? categoryId,
    String? categoryName,
    double? limitAmount,
    String? currency,
    String? period,
    double? spentAmount,
  }) {
    return SharedFamilyBudgetEntity(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      limitAmount: limitAmount ?? this.limitAmount,
      currency: currency ?? this.currency,
      period: period ?? this.period,
      spentAmount: spentAmount ?? this.spentAmount,
    );
  }
}
