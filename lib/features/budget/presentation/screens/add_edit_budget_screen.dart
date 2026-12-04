import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import '../../domain/entities/budget_entity.dart';
import '../../domain/entities/budget_period.dart';
import '../providers/budget_providers.dart';

class AddEditBudgetScreen extends ConsumerStatefulWidget {
  final BudgetEntity? budgetToEdit;

  const AddEditBudgetScreen({super.key, this.budgetToEdit});

  @override
  ConsumerState<AddEditBudgetScreen> createState() => _AddEditBudgetScreenState();
}

class _AddEditBudgetScreenState extends ConsumerState<AddEditBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _limitController;
  String? _categoryId;
  late BudgetPeriod _period;
  late bool _rollover;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final edit = widget.budgetToEdit;
    _limitController = TextEditingController(text: edit != null ? edit.limitAmount.toStringAsFixed(0) : '');
    _categoryId = edit?.categoryId;
    _period = edit?.period ?? BudgetPeriod.monthly;
    _rollover = edit?.rolloverUnused ?? false;
    if (edit != null) {
      _startDate = edit.startDate;
      _endDate = edit.endDate;
    } else {
      _applyPeriod(_period);
    }
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  void _applyPeriod(BudgetPeriod period) {
    final now = DateTime.now();
    switch (period) {
      case BudgetPeriod.weekly:
        final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
        _startDate = start;
        _endDate = start.add(const Duration(days: 6));
      case BudgetPeriod.monthly:
      case BudgetPeriod.custom:
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = DateTime(now.year, now.month + 1, 0);
    }
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (range != null) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _saving = true);
    final repo = ref.read(budgetRepositoryProvider);
    final budget = BudgetEntity(
      id: widget.budgetToEdit?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      categoryId: _categoryId,
      limitAmount: double.parse(_limitController.text.replaceAll(RegExp(r'[,.\s]'), '')),
      currency: widget.budgetToEdit?.currency ?? 'VND',
      period: _period,
      startDate: _startDate,
      endDate: _endDate,
      rolloverUnused: _rollover,
      userId: ref.read(currentUserProvider)?.uid,
    );
    try {
      if (widget.budgetToEdit == null) {
        await repo.createBudget(budget);
      } else {
        await repo.updateBudget(budget);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Budgets limit spending, so only expense categories are offered.
    final categories = (ref.watch(categoriesStreamProvider).valueOrNull ?? [])
        .where((c) => c.type == TransactionType.expense && !c.isArchived)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.budgetToEdit == null ? 'Create Budget' : 'Edit Budget')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _limitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Limit amount (VND)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (val) {
                final parsed = double.tryParse((val ?? '').replaceAll(RegExp(r'[,.\s]'), ''));
                if (parsed == null || parsed <= 0) return 'Enter a positive amount';
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              value: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Total budget (all categories)')),
                ...categories.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
              ],
              onChanged: (val) => setState(() => _categoryId = val),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<BudgetPeriod>(
              value: _period,
              decoration: const InputDecoration(
                labelText: 'Period',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              items: BudgetPeriod.values
                  .map((p) => DropdownMenuItem(value: p, child: Text(p.name.toUpperCase())))
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _period = val;
                  _applyPeriod(val);
                });
                if (val == BudgetPeriod.custom) _pickRange();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.date_range),
              title: Text(
                '${_startDate.day}/${_startDate.month}/${_startDate.year} → ${_endDate.day}/${_endDate.month}/${_endDate.year}',
              ),
              trailing: _period == BudgetPeriod.custom ? const Icon(Icons.edit) : null,
              onTap: _period == BudgetPeriod.custom ? _pickRange : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Roll over unused amount'),
              subtitle: const Text('Carry the remaining budget into the next period'),
              value: _rollover,
              onChanged: (val) => setState(() => _rollover = val),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(widget.budgetToEdit == null ? 'Create Budget' : 'Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
