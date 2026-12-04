import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/entities/transaction_source.dart';
import '../../domain/entities/category_entity.dart';
import '../providers/transaction_providers.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';
import 'smart_category_chip.dart';
import '../../../../core/utils/currency_formatter.dart';

class QuickAddBottomSheet extends ConsumerStatefulWidget {
  const QuickAddBottomSheet({super.key});

  @override
  ConsumerState<QuickAddBottomSheet> createState() => _QuickAddBottomSheetState();
}

class _QuickAddBottomSheetState extends ConsumerState<QuickAddBottomSheet> {
  String _amountStr = '0';
  TransactionType _type = TransactionType.expense;
  CategoryEntity? _selectedCategory;
  final TextEditingController _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  void _onKeyPress(String val) {
    setState(() {
      if (val == 'C') {
        _amountStr = '0';
      } else if (val == '⌫') {
        if (_amountStr.length > 1) {
          _amountStr = _amountStr.substring(0, _amountStr.length - 1);
        } else {
          _amountStr = '0';
        }
      } else {
        if (_amountStr == '0') {
          _amountStr = val;
        } else {
          _amountStr += val;
        }
      }
    });
  }

  Future<void> _saveTransaction() async {
    final amount = double.tryParse(_amountStr) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in again before saving.')),
      );
      return;
    }

    // Pick a category matching the selected type (Expense/Income); fall back to a generic id
    // instead of silently doing nothing when categories could not be loaded.
    final categories = ref.read(categoriesStreamProvider).valueOrNull ?? const <CategoryEntity>[];
    final selected = _selectedCategory?.type == _type ? _selectedCategory : null;
    final matching = categories.where((c) => c.type == _type && !c.isArchived);
    final category = selected ?? (matching.isNotEmpty ? matching.first : null);
    final categoryId = category?.id ?? (_type == TransactionType.income ? 'other_income' : 'other');
    final note = _noteController.text.trim();

    final tx = TransactionEntity(
      id: '',
      title: note.isNotEmpty ? note : (category?.name ?? (_type == TransactionType.income ? 'Income' : 'Expense')),
      amountMinor: (amount * 100).round(),
      currency: 'VND',
      categoryId: categoryId,
      type: _type,
      date: _selectedDate,
      note: note.isNotEmpty ? note : null,
      source: TransactionSource.manual,
    );

    try {
      await ref.read(addTransactionUseCaseProvider)(tx, userId: user.uid);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
      return;
    }
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction saved successfully')),
      );
    }
  }

  Future<void> _repeatLast() async {
    final user = ref.read(currentUserProvider);
    final repeatUseCase = ref.read(repeatLastTransactionUseCaseProvider);
    final repeated = await repeatUseCase(userId: user?.uid);
    if (mounted) {
      if (repeated != null) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Repeated last transaction: ${repeated.title}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No previous transaction to repeat')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      height: MediaQuery.of(context).size.height * 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header & Type Toggle & Repeat Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ToggleButtons(
                isSelected: [_type == TransactionType.expense, _type == TransactionType.income],
                onPressed: (index) {
                  setState(() {
                    _type = index == 0 ? TransactionType.expense : TransactionType.income;
                  });
                },
                borderRadius: BorderRadius.circular(8),
                children: const [
                  Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Expense')),
                  Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Income')),
                ],
              ),
              OutlinedButton.icon(
                onPressed: _repeatLast,
                icon: const Icon(Icons.repeat, size: 16),
                label: const Text('Repeat Last'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Amount Display
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Amount', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  CurrencyFormatter.format(double.tryParse(_amountStr) ?? 0.0),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _type == TransactionType.expense ? Colors.red : Colors.green,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Note & Smart Category Chip
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    hintText: 'Note or Merchant (e.g. Grab, Highlands...)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (val) {
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 8),
              SmartCategoryChip(
                query: _noteController.text,
                selectedCategory: _selectedCategory,
                type: _type,
                onCategorySelected: (cat) {
                  setState(() {
                    _selectedCategory = cat;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 8 Most Used Category Grid
          const Text('Top Categories', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          SizedBox(
            height: 90,
            child: categoriesAsync.when(
              data: (categories) {
                final filtered = categories.where((c) => c.type == _type && !c.isArchived).take(8).toList();
                if (filtered.isEmpty) return const Text('No categories available');
                return GridView.builder(
                  scrollDirection: Axis.horizontal,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 1,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.1,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final cat = filtered[index];
                    final isSelected = (_selectedCategory?.id ?? filtered.first.id) == cat.id;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.category, size: 28),
                            const SizedBox(height: 4),
                            Text(cat.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('Error loading categories'),
            ),
          ),
          const SizedBox(height: 8),

          // Numeric Keypad
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              childAspectRatio: 2.2,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              physics: const NeverScrollableScrollPhysics(),
              children: ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'].map((key) {
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    elevation: 1,
                  ),
                  onPressed: () => _onKeyPress(key),
                  child: Text(key, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                );
              }).toList(),
            ),
          ),

          // Save Button
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: _saveTransaction,
            child: const Text('Save Transaction', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
