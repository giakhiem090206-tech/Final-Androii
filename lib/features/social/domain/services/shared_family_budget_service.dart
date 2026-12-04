import '../entities/shared_family_budget_entity.dart';

class SharedFamilyBudgetService {
  static double calculateSpentAmount({
    required SharedFamilyBudgetEntity budget,
    required List<Map<String, dynamic>> memberTransactions,
  }) {
    double totalSpent = 0.0;

    for (final tx in memberTransactions) {
      final bool isPrivate = tx['isPrivate'] == true;
      if (isPrivate) {
        continue;
      }

      final String categoryId = tx['categoryId'] ?? '';
      final double amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
      final String type = tx['type'] ?? 'expense';

      if (type == 'expense' && (categoryId == budget.categoryId || budget.categoryId == 'all')) {
        totalSpent += amount;
      }
    }

    return totalSpent;
  }
}
