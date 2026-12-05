import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/budget_providers.dart';
import '../../../../core/utils/category_visuals.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import 'budget_detail_screen.dart';
import 'add_edit_budget_screen.dart';
import 'fifty_thirty_twenty_screen.dart';

class BudgetOverviewScreen extends ConsumerWidget {
  const BudgetOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summariesAsync = ref.watch(budgetSummariesProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets & Safe to Spend'),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart_outline),
            tooltip: '50/30/20 Plan',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FiftyThirtyTwentyScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddEditBudgetScreen()),
              );
            },
          ),
        ],
      ),
      body: summariesAsync.when(
        data: (summaries) {
          if (summaries.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: 'No budgets yet.\nCreate a custom budget or use the 50/30/20 financial rule.',
              actionLabel: 'Set up 50/30/20',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FiftyThirtyTwentyScreen()),
                );
              },
            );
          }

          double totalSpent = 0.0;
          double totalLimit = 0.0;
          for (final s in summaries) {
            totalSpent += s.spentAmount;
            totalLimit += s.totalLimit;
          }
          final overallPercentage = totalLimit > 0 ? (totalSpent / totalLimit) * 100 : 0.0;
          final overallRemaining = totalLimit - totalSpent;
          final overallColor = overallPercentage >= 100
              ? Colors.red
              : overallPercentage >= 80
                  ? Colors.orange
                  : Colors.green;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Overall Budget Health',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Spent: ${CurrencyFormatter.format(totalSpent)}', style: const TextStyle(fontSize: 15)),
                          Text('Limit: ${CurrencyFormatter.format(totalLimit)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (overallPercentage / 100).clamp(0.0, 1.0),
                          color: overallColor,
                          backgroundColor: Colors.grey.shade200,
                          minHeight: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Remaining: ${CurrencyFormatter.format(overallRemaining)}', style: TextStyle(color: overallRemaining < 0 ? Colors.red : Colors.green, fontWeight: FontWeight.w600)),
                          Text('${overallPercentage.toStringAsFixed(1)}% Used', style: TextStyle(color: overallColor, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.45),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                    child: Icon(Icons.auto_awesome_rounded, color: Theme.of(context).colorScheme.primary),
                  ),
                  title: const Text('50/30/20 Financial Planning Rule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: const Text('Automatically generate Needs, Wants, and Savings budgets'),
                  trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.primary),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FiftyThirtyTwentyScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Category & Total Budgets',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...summaries.map((summary) {
                final isTotal = summary.budget.categoryId == null || summary.budget.categoryId!.isEmpty;
                final matchedCat = isTotal
                    ? null
                    : categoriesAsync.valueOrNull
                        ?.where((c) => c.id == summary.budget.categoryId)
                        .firstOrNull;
                final categoryName = isTotal
                    ? 'Total Budget (All Categories)'
                    : (matchedCat?.name ?? summary.budget.categoryId!);
                final catIcon = isTotal
                    ? Icons.account_balance_wallet_rounded
                    : CategoryVisuals.iconFor(matchedCat?.icon, categoryId: summary.budget.categoryId);
                final catColor = isTotal
                    ? Theme.of(context).colorScheme.primary
                    : CategoryVisuals.colorFor(matchedCat?.color, categoryId: summary.budget.categoryId);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BudgetDetailScreen(summary: summary),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: catColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(catIcon, color: catColor, size: 20),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        categoryName,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: summary.statusColor.toColor().withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${summary.percentageUsed.toStringAsFixed(1)}%',
                                  style: TextStyle(color: summary.statusColor.toColor(), fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (summary.percentageUsed / 100).clamp(0.0, 1.0),
                              color: summary.statusColor.toColor(),
                              backgroundColor: Colors.grey.shade200,
                              minHeight: 8,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Spent: ${CurrencyFormatter.format(summary.spentAmount, currencyCode: summary.budget.currency)}', style: const TextStyle(color: Colors.grey)),
                              Text('Left: ${CurrencyFormatter.format(summary.remainingAmount, currencyCode: summary.budget.currency)}', style: TextStyle(color: summary.statusColor.toColor(), fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Safe to spend / day:', style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                              Text(CurrencyFormatter.format(summary.safeToSpendPerDay.round(), currencyCode: summary.budget.currency), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => ErrorState(message: err.toString(), onRetry: () => ref.refresh(budgetsStreamProvider)),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditBudgetScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
