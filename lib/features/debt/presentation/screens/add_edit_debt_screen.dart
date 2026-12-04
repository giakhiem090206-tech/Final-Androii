import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/debt_direction.dart';
import '../../domain/entities/interest_type.dart';
import '../../domain/entities/debt_status.dart';
import '../../domain/services/debt_reminder_service.dart';
import '../providers/debt_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class AddEditDebtScreen extends ConsumerStatefulWidget {
  const AddEditDebtScreen({super.key});

  @override
  ConsumerState<AddEditDebtScreen> createState() => _AddEditDebtScreenState();
}

class _AddEditDebtScreenState extends ConsumerState<AddEditDebtScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _counterpartyController = TextEditingController();
  final _principalController = TextEditingController();
  final _interestRateController = TextEditingController(text: '0');
  final _termController = TextEditingController(text: '12');
  final _noteController = TextEditingController();

  DebtDirection _direction = DebtDirection.borrowed;
  InterestType _interestType = InterestType.none;
  String _currency = 'VND';
  DateTime _startDate = DateTime.now();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 365));
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _counterpartyController.dispose();
    _principalController.dispose();
    _interestRateController.dispose();
    _termController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _updateDueDateFromTerm() {
    final termMonths = int.tryParse(_termController.text) ?? 12;
    setState(() {
      _dueDate = DateTime(_startDate.year, _startDate.month + termMonths, _startDate.day);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final user = ref.read(currentUserProvider);
      final principal = double.parse(_principalController.text);
      final interestRate = double.parse(_interestRateController.text);
      final termMonths = int.parse(_termController.text);

      final debt = DebtEntity(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        counterparty: _counterpartyController.text.trim(),
        direction: _direction,
        principal: principal,
        currency: _currency,
        interestRate: interestRate,
        interestType: _interestType,
        startDate: _startDate,
        termMonths: termMonths,
        dueDate: _dueDate,
        status: DebtStatus.active,
        remainingBalance: principal,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        userId: user?.uid,
      );

      final createDebt = ref.read(createDebtUseCaseProvider);
      await createDebt(debt);

      // Schedule reminder
      await DebtReminderService.scheduleDebtReminder(debt);

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving debt: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Debt / Loan'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<DebtDirection>(
                segments: const [
                  ButtonSegment(
                    value: DebtDirection.borrowed,
                    label: Text('Borrowed (I owe)'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                  ButtonSegment(
                    value: DebtDirection.lent,
                    label: Text('Lent (Owed to me)'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                ],
                selected: {_direction},
                onSelectionChanged: (val) => setState(() => _direction = val.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title / Purpose',
                  border: OutlineInputBorder(),
                  hintText: 'e.g., Bank Mortgage, John Car Loan',
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _counterpartyController,
                decoration: const InputDecoration(
                  labelText: 'Counterparty (Person or Bank)',
                  border: OutlineInputBorder(),
                  hintText: 'e.g., Vietcombank or John Doe',
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Please enter counterparty' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _principalController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Principal Amount',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || double.tryParse(v) == null || double.parse(v) <= 0) {
                          return 'Enter valid principal';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _currency,
                      decoration: const InputDecoration(
                        labelText: 'Currency',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'VND', child: Text('VND')),
                        DropdownMenuItem(value: 'USD', child: Text('USD')),
                        DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                      ],
                      onChanged: (val) => setState(() => _currency = val ?? 'VND'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<InterestType>(
                      value: _interestType,
                      decoration: const InputDecoration(
                        labelText: 'Interest Type',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: InterestType.none, child: Text('None (0%)')),
                        DropdownMenuItem(value: InterestType.flat, child: Text('Flat Rate')),
                        DropdownMenuItem(value: InterestType.reducingBalance, child: Text('Reducing Balance')),
                      ],
                      onChanged: (val) => setState(() => _interestType = val ?? InterestType.none),
                    ),
                  ),
                  if (_interestType != InterestType.none) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _interestRateController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Interest Rate (% p.a.)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _termController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Term (Months)',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => _updateDueDateFromTerm(),
                      validator: (v) => v == null || int.tryParse(v) == null || int.parse(v) <= 0 ? 'Enter term' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Due Date', style: TextStyle(fontSize: 12)),
                      subtitle: Text(_dueDate.toLocal().toString().split(' ')[0]),
                      trailing: const Icon(Icons.calendar_today, size: 20),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _dueDate,
                          firstDate: _startDate,
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (picked != null) {
                          setState(() => _dueDate = picked);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start Date'),
                subtitle: Text(_startDate.toLocal().toString().split(' ')[0]),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (picked != null) {
                    setState(() {
                      _startDate = picked;
                      _updateDueDateFromTerm();
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Note / Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const CircularProgressIndicator.adaptive()
                      : const Text('Save Debt'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
