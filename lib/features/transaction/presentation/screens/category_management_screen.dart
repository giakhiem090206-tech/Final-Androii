import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/category_visuals.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/entities/transaction_type.dart';
import '../providers/transaction_providers.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';

class CategoryManagementScreen extends ConsumerStatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  ConsumerState<CategoryManagementScreen> createState() => _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends ConsumerState<CategoryManagementScreen> {
  void _showCategoryDialog(BuildContext context, {CategoryEntity? category}) {
    final nameController = TextEditingController(text: category?.name ?? '');
    TransactionType type = category?.type ?? TransactionType.expense;
    String selectedIcon = (category?.icon.isNotEmpty ?? false) ? category!.icon : 'restaurant';
    String selectedColor = (category?.color.isNotEmpty ?? false) ? category!.color : '#FF5722';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(category == null ? 'Add Category' : 'Edit Category'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Category Name',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<TransactionType>(
                      value: type,
                      items: TransactionType.values.map((t) {
                        return DropdownMenuItem(
                          value: t,
                          child: Text(t.name.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setStateDialog(() => type = val);
                      },
                      decoration: const InputDecoration(labelText: 'Type'),
                    ),
                    const SizedBox(height: 16),
                    const Text('Icon', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryVisuals.selectableIcons.map((entry) {
                        final isChosen = selectedIcon == entry.key;
                        final color = CategoryVisuals.colorFor(selectedColor);
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setStateDialog(() => selectedIcon = entry.key),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: isChosen ? color.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isChosen ? color : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Icon(entry.value, size: 20, color: isChosen ? color : Colors.grey.shade700),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text('Color', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryVisuals.selectableColors.map((hex) {
                        final color = CategoryVisuals.colorFor(hex);
                        final isChosen = selectedColor.toUpperCase() == hex.toUpperCase();
                        return InkWell(
                          onTap: () => setStateDialog(() => selectedColor = hex),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isChosen ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: isChosen ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) return;
                    final user = ref.read(currentUserProvider);
                    final useCase = ref.read(manageCategoriesUseCaseProvider);

                    if (category == null) {
                      final newCat = CategoryEntity(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: nameController.text.trim(),
                        icon: selectedIcon,
                        color: selectedColor,
                        type: type,
                      );
                      await useCase.addCategory(newCat, userId: user?.uid);
                    } else {
                      final updated = category.copyWith(
                        name: nameController.text.trim(),
                        icon: selectedIcon,
                        color: selectedColor,
                        type: type,
                      );
                      await useCase.updateCategory(updated, userId: user?.uid);
                    }

                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final user = ref.read(currentUserProvider);
    final useCase = ref.watch(manageCategoriesUseCaseProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Categories'),
      ),
      body: categoriesAsync.when(
        data: (categories) {
          if (categories.isEmpty) return const Center(child: Text('No categories'));
          return ListView.builder(
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final color = cat.isArchived ? Colors.grey : CategoryVisuals.colorFor(cat.color, categoryId: cat.id);
              final icon = CategoryVisuals.iconFor(cat.icon, categoryId: cat.id);
              return ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                title: Text(cat.name, style: TextStyle(decoration: cat.isArchived ? TextDecoration.lineThrough : null)),
                subtitle: Text('${cat.type.name.toUpperCase()} ${cat.isArchived ? '• Archived' : ''}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(cat.isArchived ? Icons.unarchive : Icons.archive),
                      tooltip: cat.isArchived ? 'Unarchive' : 'Archive (keeps old transactions valid)',
                      onPressed: () {
                        useCase.archiveCategory(cat.id, !cat.isArchived, userId: user?.uid);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _showCategoryDialog(context, category: cat),
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Error loading categories')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
