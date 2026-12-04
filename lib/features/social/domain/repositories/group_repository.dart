import '../entities/group_entity.dart';
import '../entities/group_expense_entity.dart';
import '../entities/group_activity_entity.dart';
import '../entities/settlement_transaction_entity.dart';
import '../entities/shared_family_budget_entity.dart';

abstract class GroupRepository {
  Stream<List<GroupEntity>> watchUserGroups(String uid);
  Future<GroupEntity?> getGroupById(String groupId);
  Future<String> createGroup(GroupEntity group);
  Future<void> updateGroup(GroupEntity group);
  Future<void> deleteGroup(String groupId);
  Future<void> joinGroup(String inviteCode, String uid, String name, String email);

  Stream<List<GroupExpenseEntity>> watchGroupExpenses(String groupId);
  Future<void> addGroupExpense(GroupExpenseEntity expense);
  Future<void> updateGroupExpense(GroupExpenseEntity expense);
  Future<void> deleteGroupExpense(String groupId, String expenseId);

  Stream<List<GroupActivityEntity>> watchGroupActivities(String groupId);
  Future<void> addGroupActivity(GroupActivityEntity activity);

  Stream<List<SettlementTransactionEntity>> watchGroupSettlements(String groupId);
  Future<void> recordSettlement(SettlementTransactionEntity settlement);

  Stream<List<SharedFamilyBudgetEntity>> watchGroupBudgets(String groupId);
  Future<void> setGroupBudget(SharedFamilyBudgetEntity budget);
}
