import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/services/budget_503020_service.dart';
import '../providers/budget_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class FiftyThirtyTwentyScreen extends ConsumerStatefulWidget {
  const FiftyThirtyTwentyScreen({super.key});

  @override
  ConsumerState<FiftyThirtyTwentyScreen> createState() => _FiftyThirtyTwentyScreenState();
}

class _FiftyThirtyTwentyScreenState extends ConsumerState<FiftyThirtyTwentyScreen> {
  final _incomeController = TextEditingController(text: '20000000');
  late FiftyThirtyTwentyPlan _plan;

  @override
  void initState() {
    super.initState();
    _calculatePlan();
  }

  void _calculatePlan() {
    final income = double.tryParse(_incomeController.text) ?? 0.0;
    setState(() {
      _plan = FiftyThirtyTwentyPlan.fromIncome(income);
    });
  }

  @override
  void dispose() {
    _incomeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('50/30/20 Budget Setup'),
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
                      Text('50/30/20 Financial Planning Rule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Divide your net monthly income into 3 balanced categories: 50% for Needs (Groceries, Housing, Utilities), 30% for Wants (Dining, Hobbies, Shopping), and 20% for Savings & Debt Repayment.',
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
            onChanged: (_) => _calculatePlan(),
          ),
          const SizedBox(height: 24),
          const Text('Calculated Monthly Budget Allocation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _buildBucketCard(
            title: 'Needs (50%)',
            description: 'Rent, groceries, utilities, basic transportation, essential health.',
            amount: _plan.needsAmount,
            color: Colors.blue,
            icon: Icons.home_work_outlined,
          ),
          const SizedBox(height: 12),
          _buildBucketCard(
            title: 'Wants (30%)',
            description: 'Dining out, entertainment, shopping, vacations, subscriptions.',
            amount: _plan.wantsAmount,
            color: Colors.orange,
            icon: Icons.shopping_bag_outlined,
          ),
          const SizedBox(height: 12),
          _buildBucketCard(
            title: 'Savings & Debt (20%)',
            description: 'Emergency fund, investments, debt repayments, future savings.',
            amount: _plan.savingsAmount,
            color: Colors.green,
            icon: Icons.savings_outlined,
          ),
          const SizedBox(height: 30),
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

              final budgets = _plan.createBudgets(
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

  Widget _buildBucketCard({
    required String title,
    required String description,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
                  const SizedBox(height: 4),
                  Text(description, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${amount.toStringAsFixed(0)} ₫',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
