import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_type.dart';
import '../providers/transaction_providers.dart';

class SmartCategoryChip extends ConsumerWidget {
  final String query;
  final CategoryEntity? selectedCategory;

  /// Only categories of this type are suggested (an expense must never suggest "Salary").
  final TransactionType? type;
  final ValueChanged<CategoryEntity> onCategorySelected;

  const SmartCategoryChip({
    super.key,
    required this.query,
    this.selectedCategory,
    required this.onCategorySelected,
    this.type,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final transactionsAsync = ref.watch(transactionsStreamProvider);
    final suggestUseCase = ref.watch(suggestCategoryUseCaseProvider);

    return categoriesAsync.when(
      data: (allCategories) {
        final categories = allCategories
            .where((c) => !c.isArchived && (type == null || c.type == type))
            .toList();
        if (categories.isEmpty) return const SizedBox.shrink();

        final recentTx = transactionsAsync.valueOrNull ?? [];
        final suggestedId = suggestUseCase.execute(
          query: query,
          recentTransactions: recentTx,
          categories: categories,
        );

        final suggestedCategory = categories.firstWhere(
          (c) => c.id == suggestedId,
          orElse: () => categories.first,
        );

        final active = (selectedCategory != null && categories.any((c) => c.id == selectedCategory!.id))
            ? selectedCategory!
            : suggestedCategory;

        return InkWell(
          onTap: () {
            // Show category picker bottom sheet or dialog
            _showCategoryPicker(context, categories, active, onCategorySelected);
          },
          borderRadius: BorderRadius.circular(20),
          child: Chip(
            avatar: const Icon(Icons.auto_awesome, size: 16, color: Colors.amber),
            label: Text(active.name),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5),
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  void _showCategoryPicker(
    BuildContext context,
    List<CategoryEntity> categories,
    CategoryEntity current,
    ValueChanged<CategoryEntity> onSelected,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Category', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 1.1,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: categories.where((c) => !c.isArchived).length,
                  itemBuilder: (context, index) {
                    final cat = categories.where((c) => !c.isArchived).toList()[index];
                    final isSelected = cat.id == current.id;
                    return InkWell(
                      onTap: () {
                        onSelected(cat);
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.shade300,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.category, color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey),
                            const SizedBox(height: 4),
                            Text(cat.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
