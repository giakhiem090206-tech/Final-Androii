import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_expense_entity.dart';
import '../../domain/entities/group_activity_entity.dart';
import '../../domain/entities/settlement_transaction_entity.dart';
import '../../domain/entities/shared_family_budget_entity.dart';
import '../../domain/repositories/group_repository.dart';
import '../../data/repositories/group_repository_impl.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepositoryImpl();
});

final userGroupsProvider = StreamProvider<List<GroupEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  final repo = ref.watch(groupRepositoryProvider);
  return repo.watchUserGroups(user.uid);
});

final selectedGroupIdProvider = StateProvider<String?>((ref) => null);

final selectedGroupProvider = FutureProvider<GroupEntity?>((ref) async {
  final groupId = ref.watch(selectedGroupIdProvider);
  if (groupId == null) return null;
  final repo = ref.watch(groupRepositoryProvider);
  return repo.getGroupById(groupId);
});

final groupExpensesProvider = StreamProvider.autoDispose.family<List<GroupExpenseEntity>, String>((ref, groupId) {
  final repo = ref.watch(groupRepositoryProvider);
  return repo.watchGroupExpenses(groupId);
});

final groupActivitiesProvider = StreamProvider.autoDispose.family<List<GroupActivityEntity>, String>((ref, groupId) {
  final repo = ref.watch(groupRepositoryProvider);
  return repo.watchGroupActivities(groupId);
});

final groupSettlementsProvider = StreamProvider.autoDispose.family<List<SettlementTransactionEntity>, String>((ref, groupId) {
  final repo = ref.watch(groupRepositoryProvider);
  return repo.watchGroupSettlements(groupId);
});

final groupBudgetsProvider = StreamProvider.autoDispose.family<List<SharedFamilyBudgetEntity>, String>((ref, groupId) {
  final repo = ref.watch(groupRepositoryProvider);
  return repo.watchGroupBudgets(groupId);
});
