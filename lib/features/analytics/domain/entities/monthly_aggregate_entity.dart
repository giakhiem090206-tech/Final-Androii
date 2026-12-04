class MonthlyAggregateEntity {
  final String yearMonth; // Format 'yyyy-MM', e.g. '2025-05'
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int netSavingsMinor;
  final Map<String, int> categoryExpensesMinor; // categoryId -> total expense minor
  final Map<String, int> categoryIncomesMinor;  // categoryId -> total income minor
  final Map<String, int> dailyExpensesMinor;    // 'yyyy-MM-dd' -> total expense minor
  final Map<String, int> dailyIncomesMinor;     // 'yyyy-MM-dd' -> total income minor
  final int transactionCount;
  final DateTime updatedAt;
  final String currency;

  const MonthlyAggregateEntity({
    required this.yearMonth,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.netSavingsMinor,
    required this.categoryExpensesMinor,
    required this.categoryIncomesMinor,
    required this.dailyExpensesMinor,
    required this.dailyIncomesMinor,
    required this.transactionCount,
    required this.updatedAt,
    this.currency = 'VND',
  });

  double get totalIncomeMajor => totalIncomeMinor / 100.0;
  double get totalExpenseMajor => totalExpenseMinor / 100.0;
  double get netSavingsMajor => netSavingsMinor / 100.0;

  double get savingsRate {
    if (totalIncomeMinor <= 0) return 0.0;
    final rate = (netSavingsMinor / totalIncomeMinor) * 100.0;
    return rate.clamp(-100.0, 100.0);
  }

  MonthlyAggregateEntity copyWith({
    String? yearMonth,
    int? totalIncomeMinor,
    int? totalExpenseMinor,
    int? netSavingsMinor,
    Map<String, int>? categoryExpensesMinor,
    Map<String, int>? categoryIncomesMinor,
    Map<String, int>? dailyExpensesMinor,
    Map<String, int>? dailyIncomesMinor,
    int? transactionCount,
    DateTime? updatedAt,
    String? currency,
  }) {
    return MonthlyAggregateEntity(
      yearMonth: yearMonth ?? this.yearMonth,
      totalIncomeMinor: totalIncomeMinor ?? this.totalIncomeMinor,
      totalExpenseMinor: totalExpenseMinor ?? this.totalExpenseMinor,
      netSavingsMinor: netSavingsMinor ?? this.netSavingsMinor,
      categoryExpensesMinor: categoryExpensesMinor ?? this.categoryExpensesMinor,
      categoryIncomesMinor: categoryIncomesMinor ?? this.categoryIncomesMinor,
      dailyExpensesMinor: dailyExpensesMinor ?? this.dailyExpensesMinor,
      dailyIncomesMinor: dailyIncomesMinor ?? this.dailyIncomesMinor,
      transactionCount: transactionCount ?? this.transactionCount,
      updatedAt: updatedAt ?? this.updatedAt,
      currency: currency ?? this.currency,
    );
  }
}
