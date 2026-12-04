import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/repayment_entity.dart';
import '../providers/debt_providers.dart';

class RecordRepaymentBottomSheet extends ConsumerStatefulWidget {
  final DebtEntity debt;

  const RecordRepaymentBottomSheet({super.key, required this.debt});

  @override
  ConsumerState<RecordRepaymentBottomSheet> createState() => _RecordRepaymentBottomSheetState();
}

class _RecordRepaymentBottomSheetState extends ConsumerState<RecordRepaymentBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _principalController;
  late final TextEditingController _interestController;
  late final TextEditingController _noteController;
  DateTime _selectedDate = DateTime.now();
  bool _autoCreateTransaction = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.debt.remainingBalance.toStringAsFixed(0));
    _principalController = TextEditingController(text: widget.debt.remainingBalance.toStringAsFixed(0));
    _interestController = TextEditingController(text: '0');
    _noteController = TextEditingController();

    _amountController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    // Default all amount to principal unless adjusted
    _principalController.text = amount.toStringAsFixed(0);
    _interestController.text = '0';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _principalController.dispose();
    _interestController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final amount = double.parse(_amountController.text);
      final principal = double.parse(_principalController.text);
      final interest = double.parse(_interestController.text);

      final repayment = RepaymentEntity(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        debtId: widget.debt.id,
        amount: amount,
        date: _selectedDate,
        principalPortion: principal,
        interestPortion: interest,
        note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      );

      final recordRepayment = ref.read(recordRepaymentUseCaseProvider);
      await recordRepayment(
        repayment,
        autoCreateTransaction: _autoCreateTransaction,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error recording repayment: $e')),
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
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Record Repayment: ${widget.debt.title}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Repayment Amount (${widget.debt.currency})',
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || double.tryParse(value) == null || double.parse(value) <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _principalController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Principal Portion',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _interestController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Interest Portion',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repayment Date'),
                subtitle: Text(_selectedDate.toLocal().toString().split(' ')[0]),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: widget.debt.startDate,
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-create Transaction'),
                subtitle: Text(widget.debt.direction.name == 'borrowed'
                    ? 'Creates an expense transaction for repayment'
                    : 'Creates an income transaction for repayment received'),
                value: _autoCreateTransaction,
                onChanged: (val) => setState(() => _autoCreateTransaction = val),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const CircularProgressIndicator.adaptive()
                      : const Text('Save Repayment'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
