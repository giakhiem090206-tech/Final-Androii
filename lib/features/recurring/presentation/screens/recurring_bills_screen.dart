import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/recurring_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import 'add_edit_recurring_screen.dart';

class RecurringBillsScreen extends ConsumerWidget {
  const RecurringBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rulesAsync = ref.watch(recurringRulesStreamProvider);
    final smsTestMode = ref.watch(smsTestModeProvider);
    final scheduler = ref.watch(recurringSchedulerServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recurring Bills & Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddEditRecurringScreen()),
              );
            },
          ),
        ],
      ),
      body: rulesAsync.when(
        data: (rules) {
          if (rules.isEmpty) {
            return EmptyState(
              icon: Icons.repeat,
              title: 'No Recurring Payments',
              message: 'Add subscriptions, utility bills, or monthly fees to automatically schedule reminders.',
              actionLabel: 'Add Recurring Bill',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddEditRecurringScreen()),
                );
              },
            );
          }

          final now = DateTime.now();
          final overdueCount = rules.where((r) => r.nextDueDate.isBefore(now)).length;
          final dueSoonCount = rules.where((r) {
            final diff = r.nextDueDate.difference(now).inDays;
            return diff >= 0 && diff <= r.reminderLeadDays;
          }).length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header Summary Card
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryStat('Total Bills', '${rules.length}', Colors.blue),
                      _buildSummaryStat('Due Soon', '$dueSoonCount', Colors.orange),
                      _buildSummaryStat('Overdue', '$overdueCount', Colors.red),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Reminder channels (in-app notification, e-mail, SMS)
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    const ListTile(
                      leading: Icon(Icons.notifications_active_outlined, color: Colors.green),
                      title: Text('In-app notifications'),
                      subtitle: Text('Sent before each due date (reminder lead time)'),
                      trailing: Icon(Icons.check_circle, color: Colors.green),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.email_outlined, color: Colors.blue),
                      title: const Text('Email reminder'),
                      subtitle: const Text('Sends a reminder for the next bill due'),
                      trailing: TextButton(
                        child: const Text('Send test'),
                        onPressed: () async {
                          await scheduler.sendEmailReminder(
                            recipientEmail: ref.read(currentUserProvider)?.email ?? '',
                            billTitle: rules.first.title,
                            amount: rules.first.amount,
                            currency: rules.first.currency,
                            dueDate: rules.first.nextDueDate,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Email reminder queued.')),
                            );
                          }
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.sms_outlined, color: Colors.orange),
                      title: const Text('SMS test mode'),
                      subtitle: const Text('Simulate SMS reminders without carrier fees'),
                      value: smsTestMode,
                      onChanged: (val) {
                        ref.read(smsTestModeProvider.notifier).state = val;
                        scheduler.smsTestModeEnabled = val;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              const Text('All Recurring Payments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),

              ...rules.map((rule) {
                final isOverdue = rule.nextDueDate.isBefore(now);
                final daysUntilDue = rule.nextDueDate.difference(now).inDays;
                final isDueSoon = daysUntilDue >= 0 && daysUntilDue <= rule.reminderLeadDays;

                Color statusColor = Colors.green;
                String statusText = 'Upcoming';
                if (isOverdue) {
                  statusColor = Colors.red;
                  statusText = 'Overdue';
                } else if (isDueSoon) {
                  statusColor = Colors.orange;
                  statusText = 'Due in $daysUntilDue d';
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: statusColor.withOpacity(0.15),
                              child: Icon(Icons.repeat, color: statusColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(rule.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${rule.frequency.name.toUpperCase()} • Due: ${rule.nextDueDate.toLocal().toString().split(' ')[0]}',
                                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  CurrencyFormatter.format(rule.amount, currencyCode: rule.currency),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    statusText,
                                    style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              rule.autoCreateTransaction ? '⚡ Auto-records transaction' : 'Manual record',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: statusColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.check, size: 16),
                              label: const Text('Mark as Paid'),
                              onPressed: () async {
                                final repo = ref.read(recurringRepositoryProvider);
                                final user = ref.read(currentUserProvider);
                                await repo.markAsPaid(rule.id, userId: user?.uid);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Marked "${rule.title}" as paid! Next due date updated.')),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => ErrorState(message: err.toString(), onRetry: () => ref.refresh(recurringRulesStreamProvider)),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditRecurringScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      ],
    );
  }
}
