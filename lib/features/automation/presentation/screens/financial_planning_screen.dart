import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../domain/services/financial_planning_service.dart';
import '../../../budget/presentation/providers/budget_providers.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../budget/domain/services/budget_503020_service.dart';

class FinancialPlanningScreen extends ConsumerStatefulWidget {
  const FinancialPlanningScreen({super.key});

  @override
  ConsumerState<FinancialPlanningScreen> createState() => _FinancialPlanningScreenState();
}

class _FinancialPlanningScreenState extends ConsumerState<FinancialPlanningScreen> {
  final _incomeController = TextEditingController(text: '20000000');
  double _monthlyIncome = 20000000.0;

  @override
  void initState() {
    super.initState();
    _monthlyIncome = double.tryParse(_incomeController.text) ?? 20000000.0;
  }

  @override
  void dispose() {
    _incomeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final bucketActuals = FinancialPlanningService.calculatePlanVsActual(
      monthlyIncome: _monthlyIncome,
      transactions: transactions,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Planning (50/30/20 & Actuals)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.amber),
                      SizedBox(width: 8),
                      Text('Smart 50/30/20 Plan vs Actual', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Compare your budgeted 50/30/20 targets with actual spending mapped automatically from your transactions.',
                    style: TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _incomeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Net Monthly Income (VND)',
              prefixIcon: Icon(Icons.payments),
              border: OutlineInputBorder(),
            ),
            onChanged: (val) {
              setState(() {
                _monthlyIncome = double.tryParse(val) ?? 0.0;
              });
            },
          ),
          const SizedBox(height: 24),
          const Text('Plan vs Actual Comparison', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: _monthlyIncome > 0 ? _monthlyIncome * 0.6 : 10000000,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        switch (value.toInt()) {
                          case 0:
                            return const Text('Needs', style: TextStyle(fontSize: 11));
                          case 1:
                            return const Text('Wants', style: TextStyle(fontSize: 11));
                          case 2:
                            return const Text('Savings', style: TextStyle(fontSize: 11));
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: bucketActuals.asMap().entries.map((entry) {
                  final index = entry.key;
                  final b = entry.value;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: b.plannedAmount,
                        color: Colors.blue.withOpacity(0.6),
                        width: 14,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      BarChartRodData(
                        toY: b.actualAmount,
                        color: b.isExceeded ? Colors.red : Colors.green,
                        width: 14,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IndicatorDot(color: Colors.blue, text: 'Planned'),
              SizedBox(width: 16),
              IndicatorDot(color: Colors.green, text: 'Actual (Safe)'),
              SizedBox(width: 16),
              IndicatorDot(color: Colors.red, text: 'Actual (Exceeded)'),
            ],
          ),
          const SizedBox(height: 24),
          ...bucketActuals.map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(b.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(
                              'Actual: ${b.actualAmount.toStringAsFixed(0)} ₫ / Plan: ${b.plannedAmount.toStringAsFixed(0)} ₫',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: b.isExceeded ? Colors.red : Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: b.plannedAmount > 0 ? (b.actualAmount / b.plannedAmount).clamp(0.0, 1.0) : 0.0,
                          backgroundColor: Colors.grey.shade200,
                          color: b.isExceeded ? Colors.red : Theme.of(context).colorScheme.primary,
                          minHeight: 8,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          b.isExceeded
                              ? '⚠️ Exceeded planned budget by ${(b.actualAmount - b.plannedAmount).toStringAsFixed(0)} ₫'
                              : '✅ Within budget (${(b.plannedAmount - b.actualAmount).toStringAsFixed(0)} ₫ remaining)',
                          style: TextStyle(fontSize: 12, color: b.isExceeded ? Colors.red : Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Auto-Create 50/30/20 Budgets', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            onPressed: () async {
              final user = ref.read(currentUserProvider);
              final repo = ref.read(budgetRepositoryProvider);

              final now = DateTime.now();
              final startDate = DateTime(now.year, now.month, 1);
              final endDate = DateTime(now.year, now.month + 1, 0);

              final plan = FiftyThirtyTwentyPlan.fromIncome(_monthlyIncome);
              final budgets = plan.createBudgets(
                currency: 'VND',
                startDate: startDate,
                endDate: endDate,
                userId: user?.uid,
              );

              for (final b in budgets) {
                await repo.createBudget(b);
              }

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Created 50/30/20 Budgets successfully!')),
                );
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
    );
  }
}

class IndicatorDot extends StatelessWidget {
  final Color color;
  final String text;

  const IndicatorDot({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
