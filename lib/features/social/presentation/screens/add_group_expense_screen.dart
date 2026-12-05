import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/expense_split_entity.dart';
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
  final Map<String, TextEditingController> _customControllers = {};
  String _category = 'Food & Drinks';
  SplitMethod _splitMethod = SplitMethod.splitEqually;
  late String _paidByUid;
  String? _splitError;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _paidByUid = widget.group.members.any((m) => m.uid == user?.uid)
        ? user!.uid
        : widget.group.members.first.uid;
    _initCustomControllers();
  }

  void _initCustomControllers() {
    final count = widget.group.members.isEmpty ? 1 : widget.group.members.length;
    final defaultPct = (100.0 / count).toStringAsFixed(count == 3 ? 2 : 0);
    for (final m in widget.group.members) {
      _customControllers[m.uid] = TextEditingController(text: defaultPct);
    }
  }

  void _onSplitMethodChanged(SplitMethod method) {
    setState(() {
      _splitMethod = method;
      _splitError = null;
      final count = widget.group.members.isEmpty ? 1 : widget.group.members.length;
      final total = double.tryParse(_amountController.text.trim()) ?? 0.0;
      for (final m in widget.group.members) {
        final ctrl = _customControllers.putIfAbsent(m.uid, () => TextEditingController());
        if (method == SplitMethod.percentage) {
          ctrl.text = (100.0 / count).toStringAsFixed(count == 3 ? 2 : 0);
        } else if (method == SplitMethod.exactAmounts) {
          ctrl.text = total > 0 ? (total / count).round().toString() : '0';
        } else if (method == SplitMethod.shares) {
          ctrl.text = '1';
        }
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    for (final c in _customControllers.values) {
      c.dispose();
    }
    super.dispose();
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
                if (val != null) _onSplitMethodChanged(val);
              },
            ),
            if (_splitMethod != SplitMethod.splitEqually) ...[
              const SizedBox(height: 16),
              Text(
                _splitMethod == SplitMethod.percentage
                    ? 'Member Percentages (must sum to 100%)'
                    : _splitMethod == SplitMethod.exactAmounts
                        ? 'Exact Amounts (${widget.group.currency})'
                        : 'Member Shares',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ...widget.group.members.map((m) {
                final ctrl = _customControllers.putIfAbsent(m.uid, () => TextEditingController(text: '0'));
                final suffix = _splitMethod == SplitMethod.percentage
                    ? '%'
                    : _splitMethod == SplitMethod.exactAmounts
                        ? widget.group.currency
                        : 'shares';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Expanded(flex: 3, child: Text(m.name)),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: ctrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setState(() => _splitError = null),
                          decoration: InputDecoration(
                            isDense: true,
                            suffixText: suffix,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            if (_splitError != null) ...[
              const SizedBox(height: 8),
              Text(
                _splitError!,
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
              ),
            ],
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
                if (title.isEmpty || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(title.isEmpty ? 'Please enter a title' : 'Amount must be greater than 0'),
                  ));
                  return;
                }

                List<ExpenseSplitEntity>? initialSplits;
                if (_splitMethod == SplitMethod.percentage) {
                  double sumPct = 0.0;
                  initialSplits = [];
                  for (final m in widget.group.members) {
                    final pct = double.tryParse(_customControllers[m.uid]?.text.trim() ?? '') ?? -1;
                    if (pct < 0) {
                      setState(() => _splitError = 'Invalid percentage for ${m.name}');
                      return;
                    }
                    sumPct += pct;
                    initialSplits.add(ExpenseSplitEntity(uid: m.uid, amount: 0, percentage: pct, shares: 1));
                  }
                  if ((sumPct - 100.0).abs() > 0.05) {
                    final msg = 'Percentages must add up to 100% (currently ${sumPct.toStringAsFixed(1)}%)';
                    setState(() => _splitError = msg);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                    return;
                  }
                } else if (_splitMethod == SplitMethod.exactAmounts) {
                  double sumAmt = 0.0;
                  initialSplits = [];
                  for (final m in widget.group.members) {
                    final val = double.tryParse(_customControllers[m.uid]?.text.trim() ?? '') ?? -1;
                    if (val < 0) {
                      setState(() => _splitError = 'Invalid amount for ${m.name}');
                      return;
                    }
                    sumAmt += val;
                    final pct = amount > 0 ? (val / amount) * 100.0 : 0.0;
                    initialSplits.add(ExpenseSplitEntity(uid: m.uid, amount: val, percentage: pct, shares: 1));
                  }
                  if ((sumAmt - amount).abs() > 1.0) {
                    final msg = 'Exact amounts must add up to ${amount.toStringAsFixed(0)} (currently ${sumAmt.toStringAsFixed(0)})';
                    setState(() => _splitError = msg);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                    return;
                  }
                } else if (_splitMethod == SplitMethod.shares) {
                  double sumShares = 0.0;
                  initialSplits = [];
                  for (final m in widget.group.members) {
                    final sh = double.tryParse(_customControllers[m.uid]?.text.trim() ?? '') ?? 0;
                    sumShares += sh;
                    initialSplits.add(ExpenseSplitEntity(uid: m.uid, amount: 0, percentage: 0, shares: sh));
                  }
                  if (sumShares <= 0) {
                    const msg = 'Total shares must be greater than 0';
                    setState(() => _splitError = msg);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(msg)));
                    return;
                  }
                }

                final splits = GroupSplitService.calculateSplits(
                  totalAmount: amount,
                  method: _splitMethod,
                  memberUids: memberUids,
                  initialSplits: initialSplits,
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
