import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/debt_status.dart';
import '../../domain/entities/debt_direction.dart';
import '../providers/debt_providers.dart';
import '../widgets/overdue_debts_card.dart';
import '../../../../core/widgets/amount_text.dart';

class DebtListScreen extends ConsumerWidget {
  const DebtListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredDebts = ref.watch(filteredDebtsProvider);
    final filter = ref.watch(debtFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debts & Loans'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              onChanged: (q) => ref.read(debtFilterProvider.notifier).setSearchQuery(q),
              decoration: InputDecoration(
                hintText: 'Search debts or counterparty...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        children: [
          const OverdueDebtsCard(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: filter.statusFilter == null && filter.directionFilter == null,
                    onSelected: (_) => ref.read(debtFilterProvider.notifier).clearFilters(),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Borrowed'),
                    selected: filter.directionFilter == DebtDirection.borrowed,
                    onSelected: (selected) => ref
                        .read(debtFilterProvider.notifier)
                        .setDirectionFilter(selected ? DebtDirection.borrowed : null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Lent'),
                    selected: filter.directionFilter == DebtDirection.lent,
                    onSelected: (selected) => ref
                        .read(debtFilterProvider.notifier)
                        .setDirectionFilter(selected ? DebtDirection.lent : null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Active'),
                    selected: filter.statusFilter == DebtStatus.active,
                    onSelected: (selected) => ref
                        .read(debtFilterProvider.notifier)
                        .setStatusFilter(selected ? DebtStatus.active : null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Overdue'),
                    selected: filter.statusFilter == DebtStatus.overdue,
                    onSelected: (selected) => ref
                        .read(debtFilterProvider.notifier)
                        .setStatusFilter(selected ? DebtStatus.overdue : null),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Paid Off'),
                    selected: filter.statusFilter == DebtStatus.paidOff,
                    onSelected: (selected) => ref
                        .read(debtFilterProvider.notifier)
                        .setStatusFilter(selected ? DebtStatus.paidOff : null),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          filteredDebts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Center(child: Text('No debts found.')),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredDebts.length,
                  itemBuilder: (context, index) {
                    final debt = filteredDebts[index];
                    final isBorrowed = debt.direction == DebtDirection.borrowed;

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isBorrowed ? Colors.red.shade100 : Colors.green.shade100,
                          child: Icon(
                            isBorrowed ? Icons.arrow_downward : Icons.arrow_upward,
                            color: isBorrowed ? Colors.red : Colors.green,
                          ),
                        ),
                        title: Text(debt.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${debt.counterparty} • Due: ${debt.dueDate.toLocal().toString().split(' ')[0]}'),
                        trailing: AmountText(
                          amount: debt.remainingBalance,
                          currencyCode: debt.currency,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () {
                          context.push('/debts/detail', extra: debt);
                        },
                      ),
                    );
                  },
                ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/debts/add');
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Debt'),
      ),
    );
  }
}
