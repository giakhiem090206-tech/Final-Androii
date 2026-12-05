import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/voice/vietnamese_money_parser.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/transaction_providers.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/entities/transaction_source.dart';

class VoiceTransactionConfirmModal extends ConsumerStatefulWidget {
  final ParsedTransaction parsed;

  const VoiceTransactionConfirmModal({super.key, required this.parsed});

  @override
  ConsumerState<VoiceTransactionConfirmModal> createState() => _VoiceTransactionConfirmModalState();
}

class _VoiceTransactionConfirmModalState extends ConsumerState<VoiceTransactionConfirmModal> {
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  late TransactionType _type;
  late DateTime _date;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.parsed.amount.toStringAsFixed(0));
    _noteController = TextEditingController(text: widget.parsed.note);
    _type = widget.parsed.type;
    _date = widget.parsed.date;
    _selectedCategoryId = widget.parsed.suggestedCategory;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.mic, color: Colors.green),
          SizedBox(width: 8),
          Text('Voice Transaction Preview'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Raw transcript: "${widget.parsed.rawText}"', style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
            const SizedBox(height: 16),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TransactionType>(
              value: _type,
              decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: TransactionType.expense, child: Text('Expense')),
                DropdownMenuItem(value: TransactionType.income, child: Text('Income')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _type = val);
              },
            ),
            const SizedBox(height: 12),
            categoriesAsync.when(
              data: (categories) {
                if (_selectedCategoryId == null && categories.isNotEmpty) {
                  _selectedCategoryId = categories.first.id;
                }
                return DropdownButtonFormField<String>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                  items: categories.map((c) {
                    return DropdownMenuItem(value: c.id, child: Text(c.name));
                  }).toList(),
                  onChanged: (val) {
                    setState(() => _selectedCategoryId = val);
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Failed to load categories'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note / Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Date: ${_date.toLocal().toString().split(' ')[0]}'),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() => _date = picked);
                    }
                  },
                  child: const Text('Change Date'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final amountVal = double.tryParse(_amountController.text.trim()) ?? 0.0;
            if (amountVal <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Amount must be greater than 0')),
              );
              return;
            }
            final amountMinor = (amountVal * 100).round();
            final user = ref.read(currentUserProvider);
            final addTransaction = ref.read(addTransactionUseCaseProvider);

            final transaction = TransactionEntity(
              id: '',
              title: _noteController.text.trim().isNotEmpty ? _noteController.text.trim() : 'Voice Transaction',
              amountMinor: amountMinor,
              categoryId: _selectedCategoryId ?? 'other',
              type: _type,
              date: _date,
              source: TransactionSource.voice,
              note: _noteController.text.trim(),
            );

            await addTransaction(transaction, userId: user?.uid);

            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Voice transaction saved successfully!')),
              );
            }
          },
          child: const Text('Save Transaction'),
        ),
      ],
    );
  }
}
