import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/shared_family_budget_entity.dart';
import '../../domain/services/shared_family_budget_service.dart';
import '../providers/social_providers.dart';

class SharedFamilyBudgetScreen extends ConsumerWidget {
  final GroupEntity group;

  const SharedFamilyBudgetScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsAsync = ref.watch(groupBudgetsProvider(group.id));
    final expensesAsync = ref.watch(groupExpensesProvider(group.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Shared Family Budget')),
      body: budgetsAsync.when(
        data: (budgets) {
          return expensesAsync.when(
            data: (expenses) {
              final txMaps = expenses.map((e) => {
                'categoryId': e.category,
                'amount': e.amount,
                'type': 'expense',
                'isPrivate': false,
              }).toList();

              if (budgets.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No shared budgets set for this household group.'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _showAddBudgetDialog(context, ref, group),
                        child: const Text('Add Household Budget'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: budgets.length,
                itemBuilder: (context, index) {
                  final budget = budgets[index];
                  final spent = SharedFamilyBudgetService.calculateSpentAmount(
                    budget: budget,
                    memberTransactions: txMaps,
                  );
                  final progress = budget.limitAmount > 0 ? (spent / budget.limitAmount).clamp(0.0, 1.0) : 0.0;
                  final isExceeded = spent > budget.limitAmount;

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(budget.categoryName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text('${CurrencyFormatter.format(spent.round(), currencyCode: budget.currency)} / ${CurrencyFormatter.format(budget.limitAmount.round(), currencyCode: budget.currency)}',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: isExceeded ? Colors.red : Colors.green)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: progress,
                            color: isExceeded ? Colors.red : Colors.blue,
                            backgroundColor: Colors.grey[200],
                          ),
                          const SizedBox(height: 8),
                          Text('Privacy: Household budget counts all members\' tagged transactions while preserving personal hidden transactions.',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Error: $e')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddBudgetDialog(context, ref, group),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddBudgetDialog(BuildContext context, WidgetRef ref, GroupEntity group) {
    final catController = TextEditingController();
    final limitController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set Household Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: catController,
                decoration: const InputDecoration(labelText: 'Category Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: limitController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Limit Amount (${group.currency})'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final cat = catController.text.trim();
                final limit = double.tryParse(limitController.text.trim()) ?? 0.0;
                if (cat.isEmpty || limit <= 0) return;

                final budget = SharedFamilyBudgetEntity(
                  id: 'bud_${DateTime.now().millisecondsSinceEpoch}',
                  groupId: group.id,
                  categoryId: cat,
                  categoryName: cat,
                  limitAmount: limit,
                  currency: group.currency,
                  period: 'monthly',
                  spentAmount: 0.0,
                );

                final repo = ref.read(groupRepositoryProvider);
                await repo.setGroupBudget(budget);

                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
