import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/debt_status.dart';
import '../providers/debt_providers.dart';
import '../../../../core/widgets/amount_text.dart';

class OverdueDebtsCard extends ConsumerWidget {
  const OverdueDebtsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtsAsync = ref.watch(debtsStreamProvider);

    return debtsAsync.maybeWhen(
      data: (debts) {
        final overdueDebts = debts.where((d) => d.status == DebtStatus.overdue).toList();
        if (overdueDebts.isEmpty) return const SizedBox.shrink();

        return Card(
          color: Theme.of(context).colorScheme.errorContainer,
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Theme.of(context).colorScheme.error),
                    const SizedBox(width: 8),
                    Text(
                      'Overdue Debts (${overdueDebts.length})',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...overdueDebts.map((debt) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(debt.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Due: ${debt.dueDate.toLocal().toString().split(' ')[0]} • ${debt.counterparty}'),
                      trailing: AmountText(
                        amount: debt.remainingBalance,
                        currencyCode: debt.currency,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        context.push('/debts/detail', extra: debt);
                      },
                    )),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
