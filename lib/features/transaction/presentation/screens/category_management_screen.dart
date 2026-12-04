import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(category == null ? 'Add Category' : 'Edit Category'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Category Name'),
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
                ],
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
                        icon: 'category',
                        color: '#607D8B',
                        type: type,
                      );
                      await useCase.addCategory(newCat, userId: user?.uid);
                    } else {
                      final updated = category.copyWith(
                        name: nameController.text.trim(),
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
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: cat.isArchived ? Colors.grey : Colors.blue.shade100,
                  child: const Icon(Icons.category),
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
