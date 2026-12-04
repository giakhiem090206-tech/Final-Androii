import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../domain/services/budget_calculation_service.dart';
import '../providers/budget_providers.dart';
import 'add_edit_budget_screen.dart';

class BudgetDetailScreen extends ConsumerWidget {
  final BudgetSummary summary;

  const BudgetDetailScreen({super.key, required this.summary});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budget = summary.budget;
    final color = summary.statusColor.toColor();

    return Scaffold(
      appBar: AppBar(
        title: Text(budget.categoryId == null || budget.categoryId!.isEmpty ? 'Total Budget' : 'Budget Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => AddEditBudgetScreen(budgetToEdit: budget)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Delete',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Budget'),
                  content: const Text('Are you sure you want to delete this budget?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(budgetRepositoryProvider).deleteBudget(budget.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          budget.categoryId ?? 'Total Budget',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        label: Text(budget.period.name.toUpperCase()),
                        backgroundColor: color.withOpacity(0.2),
                        labelStyle: TextStyle(color: color, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (summary.percentageUsed / 100).clamp(0.0, 1.0),
                      color: color,
                      backgroundColor: Colors.grey.shade200,
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _row('Base limit', _m(budget.limitAmount, budget.currency)),
                  _row('Rollover', budget.rolloverUnused ? 'On (${_m(summary.rolloverAmount, budget.currency)})' : 'Off'),
                  _row('Effective limit', _m(summary.totalLimit, budget.currency)),
                  _row('Spent', _m(summary.spentAmount, budget.currency)),
                  _row('Remaining', _m(summary.remainingAmount, budget.currency)),
                  _row('Period', '${_d(budget.startDate)} → ${_d(budget.endDate)}'),
                  _row('Days left', '${summary.remainingDays}'),
                  _row('Safe to spend / day', _m(summary.safeToSpendPerDay, budget.currency)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Spending adjustment suggestions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...summary.adjustmentProposals.map(
            (proposal) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: const Icon(Icons.lightbulb_outline, color: Colors.blueAccent),
                title: Text(proposal),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _m(double v, String currency) => CurrencyFormatter.format(v.round(), currencyCode: currency);

  static String _d(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
