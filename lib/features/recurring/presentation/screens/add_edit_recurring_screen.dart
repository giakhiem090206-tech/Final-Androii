import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/recurring_rule_entity.dart';
import '../../domain/entities/recurring_frequency.dart';
import '../providers/recurring_providers.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class AddEditRecurringScreen extends ConsumerStatefulWidget {
  final RecurringRuleEntity? ruleToEdit;

  const AddEditRecurringScreen({super.key, this.ruleToEdit});

  @override
  ConsumerState<AddEditRecurringScreen> createState() => _AddEditRecurringScreenState();
}

class _AddEditRecurringScreenState extends ConsumerState<AddEditRecurringScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  String? _selectedCategoryId;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  late DateTime _nextDueDate;
  bool _autoCreateTransaction = true;
  int _reminderLeadDays = 3;

  @override
  void initState() {
    super.initState();
    final edit = widget.ruleToEdit;
    _titleController = TextEditingController(text: edit?.title ?? '');
    _amountController = TextEditingController(text: edit != null ? edit.amount.toString() : '');
    _selectedCategoryId = edit?.categoryId;
    _frequency = edit?.frequency ?? RecurringFrequency.monthly;
    _nextDueDate = edit?.nextDueDate ?? DateTime.now().add(const Duration(days: 7));
    _autoCreateTransaction = edit?.autoCreateTransaction ?? true;
    _reminderLeadDays = edit?.reminderLeadDays ?? 3;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ruleToEdit == null ? 'Add Recurring Bill' : 'Edit Recurring Bill'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Bill Title',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.receipt_long),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Please enter bill title';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount (VND)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) return 'Please enter amount';
                if (double.tryParse(val) == null || double.parse(val) <= 0) {
                  return 'Please enter valid positive amount';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            categoriesAsync.when(
              data: (categories) {
                return DropdownButtonFormField<String?>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: categories.where((c) => c.type == TransactionType.expense && !c.isArchived).map((c) {
                    return DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text(c.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedCategoryId = val;
                    });
                  },
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const SizedBox(),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<RecurringFrequency>(
              value: _frequency,
              decoration: const InputDecoration(
                labelText: 'Frequency',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.repeat),
              ),
              items: RecurringFrequency.values.map((f) {
                return DropdownMenuItem(
                  value: f,
                  child: Text(f.name.toUpperCase()),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _frequency = val;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: Colors.grey),
                borderRadius: BorderRadius.circular(4),
              ),
              leading: const Icon(Icons.calendar_today),
              title: const Text('Next Due Date'),
              subtitle: Text(_nextDueDate.toLocal().toString().split(' ')[0]),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _nextDueDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 30)),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                );
                if (picked != null) {
                  setState(() {
                    _nextDueDate = picked;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: _reminderLeadDays,
              decoration: const InputDecoration(
                labelText: 'Reminder Lead Time',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notifications_active),
              ),
              items: const [
                DropdownMenuItem(value: 1, child: Text('1 Day Before Due Date')),
                DropdownMenuItem(value: 3, child: Text('3 Days Before Due Date')),
                DropdownMenuItem(value: 7, child: Text('7 Days Before Due Date')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _reminderLeadDays = val;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Auto-Create Transaction on Payment'),
              subtitle: const Text('Automatically record expense transaction when marked as paid'),
              value: _autoCreateTransaction,
              onChanged: (val) {
                setState(() {
                  _autoCreateTransaction = val;
                });
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                if (_formKey.currentState?.validate() == true) {
                  final user = ref.read(currentUserProvider);
                  final repo = ref.read(recurringRepositoryProvider);
                  final scheduler = ref.read(recurringSchedulerServiceProvider);

                  final rule = RecurringRuleEntity(
                    id: widget.ruleToEdit?.id ?? '',
                    title: _titleController.text.trim(),
                    amount: double.parse(_amountController.text),
                    currency: 'VND',
                    categoryId: _selectedCategoryId,
                    frequency: _frequency,
                    nextDueDate: _nextDueDate,
                    autoCreateTransaction: _autoCreateTransaction,
                    reminderLeadDays: _reminderLeadDays,
                    isPaid: false,
                    userId: user?.uid,
                  );

                  if (widget.ruleToEdit == null) {
                    await repo.createRecurringRule(rule);
                  } else {
                    await repo.updateRecurringRule(rule);
                  }

                  await scheduler.scheduleLocalReminder(rule);

                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                }
              },
              child: Text(widget.ruleToEdit == null ? 'Save Recurring Bill' : 'Update Recurring Bill', style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
