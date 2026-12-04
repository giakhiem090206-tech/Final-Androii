import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_expense_entity.dart';
import '../../domain/entities/group_activity_entity.dart';
import '../../domain/services/group_split_service.dart';
import '../providers/social_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class AddGroupExpenseScreen extends ConsumerStatefulWidget {
  final GroupEntity group;

  const AddGroupExpenseScreen({super.key, required this.group});

  @override
  ConsumerState<AddGroupExpenseScreen> createState() => _AddGroupExpenseScreenState();
}

class _AddGroupExpenseScreenState extends ConsumerState<AddGroupExpenseScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _category = 'Food & Drinks';
  SplitMethod _splitMethod = SplitMethod.splitEqually;
  late String _paidByUid;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _paidByUid = user?.uid ?? widget.group.members.first.uid;
  }

  @override
  Widget build(BuildContext context) {
    final memberUids = widget.group.members.map((m) => m.uid).toList();
    final decimalPlaces = widget.group.currency == 'VND' ? 0 : 2;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Group Expense')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Expense Title'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount (${widget.group.currency})',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _paidByUid,
              decoration: const InputDecoration(labelText: 'Paid By'),
              items: widget.group.members.map((m) {
                return DropdownMenuItem(value: m.uid, child: Text(m.name));
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _paidByUid = val);
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<SplitMethod>(
              value: _splitMethod,
              decoration: const InputDecoration(labelText: 'Split Method'),
              items: SplitMethod.values.map((m) {
                return DropdownMenuItem(
                  value: m,
                  child: Text(m.name.replaceAll(RegExp(r'(?<!^)(?=[A-Z])'), ' ').toUpperCase()),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _splitMethod = val);
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: ['Food & Drinks', 'Transport', 'Accommodation', 'Entertainment', 'Shopping', 'Other']
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _category = val);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(labelText: 'Note (Optional)'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                final title = _titleController.text.trim();
                final amount = double.tryParse(_amountController.text.trim()) ?? 0.0;
                if (title.isEmpty || amount <= 0) return;

                final splits = GroupSplitService.calculateSplits(
                  totalAmount: amount,
                  method: _splitMethod,
                  memberUids: memberUids,
                  decimalPlaces: decimalPlaces,
                );

                final expenseId = 'exp_${DateTime.now().millisecondsSinceEpoch}';
                final expense = GroupExpenseEntity(
                  id: expenseId,
                  groupId: widget.group.id,
                  title: title,
                  amount: amount,
                  currency: widget.group.currency,
                  paidByUid: _paidByUid,
                  date: DateTime.now(),
                  splitMethod: _splitMethod,
                  splits: splits,
                  category: _category,
                  note: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : null,
                );

                final repo = ref.read(groupRepositoryProvider);
                await repo.addGroupExpense(expense);

                final currentUser = ref.read(currentUserProvider);
                final actorName = widget.group.members.firstWhere(
                  (m) => m.uid == currentUser?.uid,
                  orElse: () => widget.group.members.first,
                ).name;

                await repo.addGroupActivity(
                  GroupActivityEntity(
                    id: 'act_${DateTime.now().millisecondsSinceEpoch}',
                    groupId: widget.group.id,
                    actorUid: currentUser?.uid ?? '',
                    actorName: actorName,
                    type: ActivityType.expenseAdded,
                    description: '$actorName added "$title" ($amount ${widget.group.currency}).',
                    timestamp: DateTime.now(),
                  ),
                );

                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save Expense'),
            ),
          ],
        ),
      ),
    );
  }
}
