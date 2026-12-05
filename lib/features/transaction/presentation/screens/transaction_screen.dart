import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/entities/transaction_type.dart';
import '../providers/transaction_providers.dart';
import '../widgets/quick_add_bottom_sheet.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import '../../../../core/utils/category_visuals.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/widgets/empty_state.dart';
import 'category_management_screen.dart';
import 'tag_management_screen.dart';

class TransactionScreen extends ConsumerWidget {
  const TransactionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredTransactions = ref.watch(filteredTransactionsProvider);
    final filter = ref.watch(transactionFilterProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final categories = categoriesAsync.valueOrNull ?? [];

    // Group transactions by day
    final groupedTransactions = <String, List<TransactionEntity>>{};
    for (final tx in filteredTransactions) {
      final dateKey = DateFormat('yyyy-MM-dd').format(tx.date);
      groupedTransactions.putIfAbsent(dateKey, () => []).add(tx);
    }
    final sortedDateKeys = groupedTransactions.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category),
            tooltip: 'Manage Categories',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CategoryManagementScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.tag),
            tooltip: 'Manage Tags',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const TagManagementScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(
              Icons.filter_list,
              color: (filter.searchQuery.isNotEmpty ||
                      filter.typeFilter != null ||
                      filter.categoryIdFilter != null ||
                      filter.tagIdFilters.isNotEmpty ||
                      filter.dateRangeFilter != null)
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            onPressed: () => _showFilterDialog(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search transactions by note/payee...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filter.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => ref.read(transactionFilterProvider.notifier).setSearchQuery(''),
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
              onChanged: (val) => ref.read(transactionFilterProvider.notifier).setSearchQuery(val),
            ),
          ),
          // Active filters chip row
          if (filter.typeFilter != null || filter.categoryIdFilter != null || filter.tagIdFilters.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  if (filter.typeFilter != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text(filter.typeFilter == TransactionType.expense ? 'Expense' : 'Income'),
                        onDeleted: () => ref.read(transactionFilterProvider.notifier).setTypeFilter(null),
                      ),
                    ),
                  if (filter.categoryIdFilter != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text(categories.firstWhere((c) => c.id == filter.categoryIdFilter, orElse: () => categories.first).name),
                        onDeleted: () => ref.read(transactionFilterProvider.notifier).setCategoryFilter(null),
                      ),
                    ),
                  ...filter.tagIdFilters.map((tagId) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Chip(
                          label: Text('Tag: $tagId'),
                          onDeleted: () {
                            final updated = List<String>.from(filter.tagIdFilters)..remove(tagId);
                            ref.read(transactionFilterProvider.notifier).setTagFilters(updated);
                          },
                        ),
                      )),
                ],
              ),
            ),
          // List grouped by date
          Expanded(
            child: sortedDateKeys.isEmpty
                ? const EmptyState(message: 'No transactions found')
                : ListView.builder(
                    itemCount: sortedDateKeys.length,
                    itemBuilder: (context, index) {
                      final dateKey = sortedDateKeys[index];
                      final txList = groupedTransactions[dateKey]!;
                      final dailyTotal = txList.fold<num>(0, (sum, tx) {
                        final amt = tx.amountMinor / 100.0;
                        return tx.type == TransactionType.expense ? sum - amt : sum + amt;
                      });

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat('EEEE, MMM d, yyyy').format(DateTime.parse(dateKey)),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                AmountText(amount: dailyTotal, isIncome: dailyTotal >= 0),
                              ],
                            ),
                          ),
                          ...txList.map((tx) {
                            final category = categories.firstWhere(
                              (c) => c.id == tx.categoryId,
                              orElse: () => CategoryEntity(id: '', name: 'General', icon: 'category', color: '#607D8B', type: tx.type),
                            );

                            final catColor = CategoryVisuals.colorFor(category.color, categoryId: tx.categoryId);
                            final catIcon = CategoryVisuals.iconFor(category.icon, categoryId: tx.categoryId);

                            return Dismissible(
                              key: Key(tx.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              confirmDismiss: (direction) async {
                                return await showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Delete Transaction'),
                                    content: const Text('Are you sure you want to delete this transaction?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                                    ],
                                  ),
                                );
                              },
                              onDismissed: (direction) async {
                                final user = ref.read(currentUserProvider);
                                final repo = ref.read(transactionRepositoryProvider);
                                await repo.deleteTransaction(tx.id, userId: user?.uid);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('Transaction deleted'),
                                      action: SnackBarAction(
                                        label: 'Undo',
                                        onPressed: () {
                                          repo.addTransaction(tx, userId: user?.uid);
                                        },
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: ListTile(
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: catColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(catIcon, color: catColor, size: 22),
                                ),
                                title: Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text(
                                  tx.note != null && tx.note!.isNotEmpty ? '${category.name} • ${tx.note}' : category.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: AmountText(
                                  amount: tx.amountMinor / 100.0,
                                  currencyCode: tx.currency,
                                  isIncome: tx.type == TransactionType.income,
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (context) => const QuickAddBottomSheet(),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showFilterDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Advanced Filters'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('All Types'),
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setTypeFilter(null);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Expenses Only'),
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setTypeFilter(TransactionType.expense);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Incomes Only'),
                onTap: () {
                  ref.read(transactionFilterProvider.notifier).setTypeFilter(TransactionType.income);
                  Navigator.pop(context);
                },
              ),
              const Divider(),
              TextButton(
                onPressed: () {
                  ref.read(transactionFilterProvider.notifier).clearFilters();
                  Navigator.pop(context);
                },
                child: const Text('Clear All Filters', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );
      },
    );
  }
}
