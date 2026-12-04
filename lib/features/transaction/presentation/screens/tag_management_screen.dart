import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/tag_entity.dart';
import '../providers/transaction_providers.dart';
import '../../../../features/auth/presentation/providers/auth_providers.dart';

class TagManagementScreen extends ConsumerStatefulWidget {
  const TagManagementScreen({super.key});

  @override
  ConsumerState<TagManagementScreen> createState() => _TagManagementScreenState();
}

class _TagManagementScreenState extends ConsumerState<TagManagementScreen> {
  void _showTagDialog(BuildContext context, {TagEntity? tag}) {
    final nameController = TextEditingController(text: tag?.name ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(tag == null ? 'Add Tag' : 'Edit Tag'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Tag Name'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                final user = ref.read(currentUserProvider);
                final useCase = ref.read(manageTagsUseCaseProvider);

                if (tag == null) {
                  final newTag = TagEntity(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text.trim(),
                  );
                  await useCase.addTag(newTag, userId: user?.uid);
                } else {
                  final updated = tag.copyWith(name: nameController.text.trim());
                  await useCase.updateTag(updated, userId: user?.uid);
                }

                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(tagsStreamProvider);
    final filter = ref.watch(transactionFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage & Filter Tags'),
      ),
      body: tagsAsync.when(
        data: (tags) {
          if (tags.isEmpty) return const Center(child: Text('No tags'));
          return ListView.builder(
            itemCount: tags.length,
            itemBuilder: (context, index) {
              final tag = tags[index];
              final isSelected = filter.tagIdFilters.contains(tag.id);

              return CheckboxListTile(
                title: Text(tag.name),
                value: isSelected,
                onChanged: (val) {
                  final currentFilters = List<String>.from(filter.tagIdFilters);
                  if (val == true) {
                    currentFilters.add(tag.id);
                  } else {
                    currentFilters.remove(tag.id);
                  }
                  ref.read(transactionFilterProvider.notifier).setTagFilters(currentFilters);
                },
                secondary: IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: () => _showTagDialog(context, tag: tag),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Error loading tags')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTagDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
