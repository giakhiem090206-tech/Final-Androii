import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_member_entity.dart';
import '../providers/social_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../widgets/group_card.dart';
import 'group_detail_screen.dart';

class GroupListScreen extends ConsumerStatefulWidget {
  const GroupListScreen({super.key});

  @override
  ConsumerState<GroupListScreen> createState() => _GroupListScreenState();
}

class _GroupListScreenState extends ConsumerState<GroupListScreen> {
  void _showCreateGroupDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    GroupType selectedType = GroupType.trip;
    String selectedCurrency = 'VND';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateBuilder) {
            return AlertDialog(
              title: const Text('Create New Group'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Group Name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<GroupType>(
                      value: selectedType,
                      decoration: const InputDecoration(labelText: 'Group Type'),
                      items: GroupType.values.map((t) {
                        return DropdownMenuItem(
                          value: t,
                          child: Text(t.name.toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setStateBuilder(() => selectedType = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedCurrency,
                      decoration: const InputDecoration(labelText: 'Default Currency'),
                      items: ['VND', 'USD', 'EUR', 'JPY'].map((c) {
                        return DropdownMenuItem(value: c, child: Text(c));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setStateBuilder(() => selectedCurrency = val);
                      },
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
                    if (nameController.text.trim().isEmpty) return;
                    final user = ref.read(currentUserProvider);
                    if (user == null) return;

                    final repo = ref.read(groupRepositoryProvider);
                    final inviteCode = 'GRP_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

                    final newGroup = GroupEntity(
                      id: '',
                      name: nameController.text.trim(),
                      description: descController.text.trim(),
                      type: selectedType,
                      currency: selectedCurrency,
                      createdBy: user.uid,
                      members: [
                        GroupMemberEntity(
                          uid: user.uid,
                          name: user.displayName ?? user.email ?? 'Owner',
                          email: user.email ?? '',
                          role: GroupRole.owner,
                          joinedAt: DateTime.now(),
                        ),
                      ],
                      memberUids: [user.uid],
                      createdAt: DateTime.now(),
                      inviteCode: inviteCode,
                    );

                    await repo.createGroup(newGroup);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showJoinGroupDialog(BuildContext context) {
    final codeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Join Group'),
          content: TextField(
            controller: codeController,
            decoration: const InputDecoration(labelText: 'Enter Invite Code'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final code = codeController.text.trim();
                if (code.isEmpty) return;
                final user = ref.read(currentUserProvider);
                if (user == null) return;

                try {
                  final repo = ref.read(groupRepositoryProvider);
                  await repo.joinGroup(code, user.uid, user.displayName ?? user.email ?? 'Member', user.email ?? '');
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Successfully joined group!')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error joining group: $e')),
                    );
                  }
                }
              },
              child: const Text('Join'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(userGroupsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Groups & Shared Wallets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add),
            tooltip: 'Join Group',
            onPressed: () => _showJoinGroupDialog(context),
          ),
        ],
      ),
      body: groupsAsync.when(
        data: (groups) {
          if (groups.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.groups, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No groups yet. Create or join one!'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Create Group'),
                    onPressed: () => _showCreateGroupDialog(context),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              return GroupCard(
                group: group,
                onTap: () {
                  ref.read(selectedGroupIdProvider.notifier).state = group.id;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupDetailScreen(groupId: group.id),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateGroupDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
