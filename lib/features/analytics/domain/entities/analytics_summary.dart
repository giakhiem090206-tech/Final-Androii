class CategorySummary {
  final String categoryId;
  final String categoryName;
  final String icon;
  final String color;
  final int totalMinor;
  final double percentage;
  final int transactionCount;

  const CategorySummary({
    required this.categoryId,
    required this.categoryName,
    required this.icon,
    required this.color,
    required this.totalMinor,
    required this.percentage,
    required this.transactionCount,
  });

  double get totalMajor => totalMinor / 100.0;
}

class AnalyticsSummary {
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int netSavingsMinor;
  final double savingsRate;
  final int prevTotalIncomeMinor;
  final int prevTotalExpenseMinor;
  final double expenseChangePercentage;
  final double incomeChangePercentage;
  final List<CategorySummary> topCategories;
  final int totalTransactions;

  const AnalyticsSummary({
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.netSavingsMinor,
    required this.savingsRate,
    required this.prevTotalIncomeMinor,
    required this.prevTotalExpenseMinor,
    required this.expenseChangePercentage,
    required this.incomeChangePercentage,
    required this.topCategories,
    required this.totalTransactions,
  });

  double get totalIncomeMajor => totalIncomeMinor / 100.0;
  double get totalExpenseMajor => totalExpenseMinor / 100.0;
  double get netSavingsMajor => netSavingsMinor / 100.0;
  double get prevTotalIncomeMajor => prevTotalIncomeMinor / 100.0;
  double get prevTotalExpenseMajor => prevTotalExpenseMinor / 100.0;
}
