import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/voice/vietnamese_money_parser.dart';
import '../../../../core/voice/voice_input_service.dart';
import '../../../../core/widgets/amount_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../ai/presentation/screens/ai_hub_screen.dart';
import '../../../automation/presentation/screens/financial_planning_screen.dart';
import '../../../automation/presentation/screens/receipt_ocr_scanner_screen.dart';
import '../../../data_management/presentation/screens/backup_restore_screen.dart';
import '../../../data_management/presentation/widgets/sync_indicator_widget.dart';
import '../../../debt/presentation/widgets/overdue_debts_card.dart';
import '../../../integration/presentation/providers/investment_providers.dart';
import '../../../social/presentation/screens/group_list_screen.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import '../../../transaction/presentation/widgets/quick_add_bottom_sheet.dart';
import '../../../transaction/presentation/widgets/voice_transaction_confirm_modal.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static double _major(TransactionEntity tx) => tx.amountMinor / 100.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref.watch(transactionsStreamProvider).valueOrNull ?? const <TransactionEntity>[];
    final investments = ref.watch(investmentsProvider).valueOrNull ?? const [];

    double cashBalance = 0;
    double monthIncome = 0;
    double monthExpense = 0;
    final now = DateTime.now();
    for (final tx in transactions) {
      final amt = _major(tx);
      final isIncome = tx.type == TransactionType.income;
      final isExpense = tx.type == TransactionType.expense;
      if (isIncome) cashBalance += amt;
      if (isExpense) cashBalance -= amt;
      if (tx.date.year == now.year && tx.date.month == now.month) {
        if (isIncome) monthIncome += amt;
        if (isExpense) monthExpense += amt;
      }
    }
    final totalInvestments = investments.fold<double>(0, (sum, i) => sum + i.marketValue);
    final netWorth = cashBalance + totalInvestments;

    final recent = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTab),
        actions: [
          const Center(child: SyncIndicatorWidget()),
          IconButton(
            icon: const Icon(Icons.mic_none),
            tooltip: 'Voice input',
            onPressed: () => _startVoiceInput(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.document_scanner_outlined),
            tooltip: 'Scan receipt',
            onPressed: () => _push(context, const ReceiptOcrScannerScreen()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => const QuickAddBottomSheet(),
        ),
        icon: const Icon(Icons.add),
        label: Text(l10n.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          const OverdueDebtsCard(),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.netWorth, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  AmountText(amount: netWorth, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _metric(context, l10n.cashBalance, cashBalance)),
                      Expanded(child: _metric(context, l10n.investments, totalInvestments)),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(
                    children: [
                      Expanded(child: _metric(context, l10n.incomeThisMonth, monthIncome, color: Colors.green)),
                      Expanded(child: _metric(context, l10n.spentThisMonth, monthExpense, color: Colors.red)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.features, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.85,
            children: [
              _action(context, Icons.mic, l10n.voice, Colors.teal, () => _startVoiceInput(context, ref)),
              _action(context, Icons.document_scanner, l10n.scanReceipt, Colors.indigo,
                  () => _push(context, const ReceiptOcrScannerScreen())),
              _action(context, Icons.auto_awesome, l10n.aiInsights, Colors.deepPurple,
                  () => _push(context, const AiHubScreen())),
              _action(context, Icons.groups, l10n.groups, Colors.orange, () => _push(context, const GroupListScreen())),
              _action(context, Icons.account_balance, l10n.debts, Colors.brown, () => context.push('/debts')),
              _action(context, Icons.repeat, l10n.bills, Colors.blue, () => context.push('/recurring')),
              _action(context, Icons.trending_up, l10n.investments, Colors.purple, () => context.push('/investments')),
              _action(context, Icons.link, l10n.bankLink, Colors.green, () => context.push('/integration')),
              _action(context, Icons.pie_chart, '50/30/20', Colors.pink,
                  () => _push(context, const FinancialPlanningScreen())),
              _action(context, Icons.cloud_upload, l10n.backup, Colors.blueGrey,
                  () => _push(context, const BackupRestoreScreen())),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.recentTransactions,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              TextButton(onPressed: () => context.go('/transactions'), child: Text(l10n.viewAll)),
            ],
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text(l10n.noTransactionsHint)),
            )
          else
            ...recent.take(5).map(
                  (tx) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(tx.type == TransactionType.income ? Icons.south_west : Icons.north_east),
                    ),
                    title: Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(tx.date)),
                    trailing: AmountText(
                      amount: tx.type == TransactionType.expense ? -_major(tx) : _major(tx),
                      currencyCode: tx.currency,
                      isIncome: tx.type == TransactionType.income,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Widget _metric(BuildContext context, String label, double value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        AmountText(amount: value, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }

  Widget _action(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  /// F18 – voice entry: listen (vi_VN), parse amount/type/category, then show the confirm modal.
  Future<void> _startVoiceInput(BuildContext context, WidgetRef ref) async {
    final voice = VoiceInputService();
    final available = await voice.initialize();
    if (!context.mounted) return;
    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Speech recognition is not available on this device.')),
      );
      return;
    }

    final transcript = ValueNotifier<String>('');
    await voice.startListening(onResult: (text) => transcript.value = text);
    if (!context.mounted) return;

    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.mic, color: Colors.red), SizedBox(width: 8), Text('Listening…')]),
        content: ValueListenableBuilder<String>(
          valueListenable: transcript,
          builder: (_, value, __) => Text(
            value.isEmpty ? 'Say e.g. "ăn phở 50 nghìn" or "nhận lương 20 triệu"' : value,
            style: TextStyle(fontStyle: value.isEmpty ? FontStyle.italic : FontStyle.normal),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, transcript.value), child: const Text('Done')),
        ],
      ),
    );
    await voice.stopListening();
    transcript.dispose();
    if (text == null || text.trim().isEmpty || !context.mounted) return;

    final parsed = VietnameseMoneyParser.parse(
      text: text,
      categories: ref.read(categoriesStreamProvider).valueOrNull ?? const [],
      recentTransactions: ref.read(transactionsStreamProvider).valueOrNull ?? const [],
    );
    await showDialog<void>(
      context: context,
      builder: (_) => VoiceTransactionConfirmModal(parsed: parsed),
    );
  }
}
