import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_member_entity.dart';
import '../../domain/entities/group_activity_entity.dart';
import '../../domain/services/settle_up_service.dart';
import '../providers/social_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class SettleUpScreen extends ConsumerWidget {
  final GroupEntity group;

  const SettleUpScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(groupExpensesProvider(group.id));
    final settlementsAsync = ref.watch(groupSettlementsProvider(group.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Settle Up Balances')),
      body: expensesAsync.when(
        data: (expenses) {
          return settlementsAsync.when(
            data: (settlements) {
              final memberUids = group.members.map((m) => m.uid).toList();
              final decimalPlaces = group.currency == 'VND' ? 0 : 2;

              final suggestions = SettleUpService.calculateSettlements(
                groupId: group.id,
                currency: group.currency,
                expenses: expenses,
                existingSettlements: settlements,
                memberUids: memberUids,
                decimalPlaces: decimalPlaces,
              );

              if (suggestions.isEmpty) {
                return const Center(
                  child: Text('All balances are settled up! No transfers needed.'),
                );
              }

              return ListView.builder(
                itemCount: suggestions.length,
                itemBuilder: (context, index) {
                  final s = suggestions[index];
                  final payer = group.members.firstWhere(
                    (m) => m.uid == s.payerUid,
                    orElse: () => GroupMemberEntity(uid: s.payerUid, name: 'Unknown', email: '', role: GroupRole.member, joinedAt: DateTime.now()),
                  );
                  final payee = group.members.firstWhere(
                    (m) => m.uid == s.payeeUid,
                    orElse: () => GroupMemberEntity(uid: s.payeeUid, name: 'Unknown', email: '', role: GroupRole.member, joinedAt: DateTime.now()),
                  );

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.swap_horiz)),
                      title: Text('${payer.name} pays ${payee.name}'),
                      subtitle: Text(CurrencyFormatter.format(s.amount.round(), currencyCode: s.currency)),
                      trailing: ElevatedButton(
                        onPressed: () async {
                          final repo = ref.read(groupRepositoryProvider);
                          await repo.recordSettlement(s);

                          final currentUser = ref.read(currentUserProvider);
                          final actorName = group.members.firstWhere(
                            (m) => m.uid == currentUser?.uid,
                            orElse: () => group.members.first,
                          ).name;

                          await repo.addGroupActivity(
                            GroupActivityEntity(
                              id: 'act_${DateTime.now().millisecondsSinceEpoch}',
                              groupId: group.id,
                              actorUid: currentUser?.uid ?? '',
                              actorName: actorName,
                              type: ActivityType.settlementRecorded,
                              description: '${payer.name} paid ${payee.name} ${CurrencyFormatter.format(s.amount.round(), currencyCode: s.currency)} to settle up.',
                              timestamp: DateTime.now(),
                            ),
                          );

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Settlement recorded successfully!')),
                            );
                          }
                        },
                        child: const Text('Record'),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Error: $e')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
