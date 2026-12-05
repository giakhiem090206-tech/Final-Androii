import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/debt_entity.dart';
import '../providers/debt_providers.dart';
import '../widgets/record_repayment_bottom_sheet.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../core/utils/currency_formatter.dart';

String _statusLabel(String status) => switch (status) {
      'active' => 'Active',
      'overdue' => 'Overdue',
      'paidOff' => 'Paid off',
      _ => status,
    };

String _interestLabel(String type) => switch (type) {
      'none' => 'No interest',
      'flat' => 'Flat',
      'reducingBalance' => 'Reducing balance',
      _ => type,
    };

class DebtDetailScreen extends ConsumerWidget {
  final DebtEntity debt;

  const DebtDetailScreen({super.key, required this.debt});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the live copy from Firestore so the balance/status refresh right after a repayment
    // (the route only passes a snapshot taken when the list item was tapped).
    final debt = ref
            .watch(debtsStreamProvider)
            .valueOrNull
            ?.where((d) => d.id == this.debt.id)
            .firstOrNull ??
        this.debt;
    final calculateAmortization = ref.watch(calculateAmortizationUseCaseProvider);
    final schedule = calculateAmortization(debt);
    final repaymentsAsync = ref.watch(debtRepaymentsStreamProvider(debt.id));

    final progress = ((debt.principal - debt.remainingBalance) / (debt.principal == 0 ? 1 : debt.principal)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(debt.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.payment),
            tooltip: 'Record Repayment',
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (context) => RecordRepaymentBottomSheet(debt: debt),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(debt.counterparty, style: Theme.of(context).textTheme.titleMedium),
                      Chip(
                        label: Text(_statusLabel(debt.status.name)),
                        backgroundColor: debt.status.name == 'active'
                            ? Colors.blue.shade100
                            : (debt.status.name == 'overdue' ? Colors.red.shade100 : Colors.green.shade100),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Remaining Balance', style: TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 4),
                  AmountText(
                    amount: debt.remainingBalance,
                    currencyCode: debt.currency,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: progress, minHeight: 8),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Principal: ${CurrencyFormatter.format(debt.principal, currencyCode: debt.currency)}'),
                      Text('${(progress * 100).toStringAsFixed(1)}% Paid'),
                    ],
                  ),
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _infoColumn('Interest Rate', '${debt.interestRate}% · ${_interestLabel(debt.interestType.name)}'),
                      _infoColumn('Term', '${debt.termMonths} mos'),
                      _infoColumn('Due Date', debt.dueDate.toLocal().toString().split(' ')[0]),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Repayment History', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          repaymentsAsync.when(
            data: (repayments) {
              if (repayments.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No repayments recorded yet.'),
                  ),
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: repayments.length,
                itemBuilder: (context, index) {
                  final r = repayments[index];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.check)),
                    title: AmountText(amount: r.amount, currencyCode: debt.currency),
                    subtitle: Text('${r.date.toLocal().toString().split(' ')[0]}${r.note != null ? ' • ${r.note}' : ''}'),
                    trailing: Text('Principal: ${CurrencyFormatter.format(r.principalPortion, currencyCode: debt.currency)}'),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator.adaptive()),
            error: (e, _) => Text('Error loading repayments: $e'),
          ),
          const SizedBox(height: 24),
          Text('Amortization Schedule', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('Due Date')),
                  DataColumn(label: Text('Payment')),
                  DataColumn(label: Text('Principal')),
                  DataColumn(label: Text('Interest')),
                  DataColumn(label: Text('Balance')),
                ],
                rows: schedule.map((item) {
                  return DataRow(cells: [
                    DataCell(Text('${item.installmentNumber}')),
                    DataCell(Text(item.dueDate.toLocal().toString().split(' ')[0])),
                    DataCell(Text(CurrencyFormatter.format(item.payment, currencyCode: debt.currency))),
                    DataCell(Text(CurrencyFormatter.format(item.principal, currencyCode: debt.currency))),
                    DataCell(Text(CurrencyFormatter.format(item.interest, currencyCode: debt.currency))),
                    DataCell(Text(CurrencyFormatter.format(item.endingBalance, currencyCode: debt.currency))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoColumn(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
