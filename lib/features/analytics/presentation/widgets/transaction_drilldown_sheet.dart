import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/analytics_providers.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';

class TransactionDrilldownSheet extends ConsumerWidget {
  final String? categoryId;
  final DateTime? filterDate;

  const TransactionDrilldownSheet({
    super.key,
    this.categoryId,
    this.filterDate,
  });

  static Future<void> show(
    BuildContext context, {
    String? categoryId,
    DateTime? filterDate,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (context, scrollController) {
          return TransactionDrilldownSheet(
            categoryId: categoryId,
            filterDate: filterDate,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(periodTransactionsProvider);
    final categoryMap = ref.watch(categoryMapProvider);
    final theme = Theme.of(context);

    List<TransactionEntity> filtered = transactions;
    String headerTitle = 'Filtered Transactions';

    if (categoryId != null) {
      final cat = categoryMap[categoryId];
      headerTitle = cat != null ? 'Transactions: ${cat.name}' : 'Category Transactions';
      filtered = filtered.where((tx) => tx.categoryId == categoryId).toList();
    } else if (filterDate != null) {
      final dayStr = DateFormat('yyyy-MM-dd').format(filterDate!);
      headerTitle = 'Transactions on ${DateFormat('MMM d, yyyy').format(filterDate!)}';
      filtered = filtered.where((tx) => DateFormat('yyyy-MM-dd').format(tx.date) == dayStr).toList();
    }

    int totalMinor = 0;
    for (final tx in filtered) {
      if (tx.type == TransactionType.expense) {
        totalMinor += tx.amountMinor;
      } else if (tx.type == TransactionType.income) {
        totalMinor += tx.amountMinor;
      }
    }

    return Column(
      children: [
        // Handle bar
        const SizedBox(height: 12),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey[400],
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 12),

        // Header Title & Total
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headerTitle,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${filtered.length} transactions total',
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.format(totalMinor / 100.0),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const Divider(),

        // List of transactions
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'No transactions found for this selection.',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final tx = filtered[index];
                    final cat = categoryMap[tx.categoryId];
                    final isExpense = tx.type == TransactionType.expense;
                    final amtStr = CurrencyFormatter.format(tx.amountMinor / 100.0, currencyCode: tx.currency);

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isExpense ? Colors.red[50] : Colors.green[50],
                        child: Icon(
                          isExpense ? Icons.arrow_upward : Icons.arrow_downward,
                          color: isExpense ? Colors.red : Colors.green,
                        ),
                      ),
                      title: Text(tx.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${cat?.name ?? 'Uncategorized'} • ${DateFormat('MMM d, HH:mm').format(tx.date)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Text(
                        '${isExpense ? '-' : '+'}$amtStr',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isExpense ? Colors.red[700] : Colors.green[700],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
