import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_member_entity.dart';
import '../providers/social_providers.dart';
import '../widgets/invite_dialog.dart';
import 'add_group_expense_screen.dart';
import 'settle_up_screen.dart';
import 'shared_family_budget_screen.dart';

class GroupDetailScreen extends ConsumerWidget {
  final String groupId;

  const GroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.read(selectedGroupIdProvider.notifier).state = groupId;
    final groupAsync = ref.watch(selectedGroupProvider);
    final expensesAsync = ref.watch(groupExpensesProvider(groupId));
    final activitiesAsync = ref.watch(groupActivitiesProvider(groupId));
    final settlementsAsync = ref.watch(groupSettlementsProvider(groupId));

    return groupAsync.when(
      data: (group) {
        if (group == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Group Not Found')),
            body: const Center(child: Text('Group not found.')),
          );
        }

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(group.name),
              actions: [
                IconButton(
                  icon: const Icon(Icons.person_add_alt_1),
                  tooltip: 'Add Member',
                  onPressed: () => _showAddMemberDialog(context, ref, group),
                ),
                IconButton(
                  icon: const Icon(Icons.share),
                  tooltip: 'Invite Members',
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => InviteDialog(inviteCode: group.inviteCode, groupName: group.name),
                    );
                  },
                ),
                if (group.type == GroupType.household)
                  IconButton(
                    icon: const Icon(Icons.home_work),
                    tooltip: 'Shared Family Budget',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => SharedFamilyBudgetScreen(group: group)),
                      );
                    },
                  ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Expenses', icon: Icon(Icons.receipt_long)),
                  Tab(text: 'Balances', icon: Icon(Icons.balance)),
                  Tab(text: 'Activity Feed', icon: Icon(Icons.history)),
                  Tab(text: 'Members', icon: Icon(Icons.people)),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                expensesAsync.when(
                  data: (expenses) {
                    if (expenses.isEmpty) {
                      return const Center(child: Text('No expenses recorded yet.'));
                    }
                    return ListView.builder(
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        final exp = expenses[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          child: ListTile(
                            title: Text(exp.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Category: ${exp.category} • Paid by ${group.members.firstWhere((m) => m.uid == exp.paidByUid, orElse: () => group.members.first).name}'),
                            trailing: Text(CurrencyFormatter.format(exp.amount.round(), currencyCode: exp.currency), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),

                expensesAsync.when(
                  data: (expenses) {
                    return settlementsAsync.when(
                      data: (settlements) {
                        final Map<String, double> balances = {};
                        for (final m in group.members) {
                          balances[m.uid] = 0.0;
                        }
                        for (final exp in expenses) {
                          balances[exp.paidByUid] = (balances[exp.paidByUid] ?? 0.0) + exp.amount;
                          for (final split in exp.splits) {
                            balances[split.uid] = (balances[split.uid] ?? 0.0) - split.amount;
                          }
                        }
                        for (final s in settlements) {
                          balances[s.payerUid] = (balances[s.payerUid] ?? 0.0) + s.amount;
                          balances[s.payeeUid] = (balances[s.payeeUid] ?? 0.0) - s.amount;
                        }

                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.payment),
                                label: const Text('Settle Up Suggestions'),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => SettleUpScreen(group: group)),
                                  );
                                },
                              ),
                            ),
                            Expanded(
                              child: ListView(
                                children: group.members.map((m) {
                                  final bal = balances[m.uid] ?? 0.0;
                                  final isPositive = bal >= 0;
                                  return ListTile(
                                    leading: CircleAvatar(child: Text(m.name[0].toUpperCase())),
                                    title: Text(m.name),
                                    subtitle: Text(m.email),
                                    trailing: Text(
                                      '${bal > 0 ? '+' : ''}${CurrencyFormatter.format(bal.round(), currencyCode: group.currency)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isPositive ? Colors.green : Colors.red,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, st) => Center(child: Text('Error: $e')),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),

                activitiesAsync.when(
                  data: (activities) {
                    if (activities.isEmpty) {
                      return const Center(child: Text('No activity yet.'));
                    }
                    return ListView.builder(
                      itemCount: activities.length,
                      itemBuilder: (context, index) {
                        final act = activities[index];
                        return ListTile(
                          leading: const Icon(Icons.notifications_active),
                          title: Text(act.description),
                          subtitle: Text(act.timestamp.toString()),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),

                ListView(
                  children: group.members.map((m) {
                    return ListTile(
                      leading: CircleAvatar(child: Text(m.name[0].toUpperCase())),
                      title: Text(m.name),
                      subtitle: Text('${m.email} • Role: ${m.role.name}'),
                    );
                  }).toList(),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AddGroupExpenseScreen(group: group)),
                );
              },
              child: const Icon(Icons.add),
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, st) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }

  void _showAddMemberDialog(BuildContext context, WidgetRef ref, GroupEntity group) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Group Member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Member Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final email = emailCtrl.text.trim().isNotEmpty
                  ? emailCtrl.text.trim()
                  : '${name.toLowerCase().replaceAll(RegExp(r'\s+'), '.')}@member.local';
              final newUid = 'member_${DateTime.now().millisecondsSinceEpoch}';
              final newMember = GroupMemberEntity(
                uid: newUid,
                name: name,
                email: email,
                role: GroupRole.member,
                joinedAt: DateTime.now(),
              );
              final updated = group.copyWith(
                members: [...group.members, newMember],
                memberUids: [...group.memberUids, newUid],
              );
              await ref.read(groupRepositoryProvider).updateGroup(updated);
              ref.invalidate(selectedGroupProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
