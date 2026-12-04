import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_member_entity.dart';
import '../../domain/entities/group_expense_entity.dart';
import '../../domain/entities/group_activity_entity.dart';
import '../../domain/entities/settlement_transaction_entity.dart';
import '../../domain/entities/shared_family_budget_entity.dart';
import '../../domain/repositories/group_repository.dart';
import '../models/group_model.dart';
import '../models/group_member_model.dart';
import '../models/group_expense_model.dart';
import '../models/group_activity_model.dart';
import '../models/settlement_transaction_model.dart';
import '../models/shared_family_budget_model.dart';

class GroupRepositoryImpl implements GroupRepository {
  final FirebaseFirestore _firestore;

  GroupRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<GroupEntity>> watchUserGroups(String uid) {
    return _firestore
        .collection('groups')
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map<GroupEntity>((doc) => GroupModel.fromFirestore(doc)).toList());
  }

  @override
  Future<GroupEntity?> getGroupById(String groupId) async {
    final doc = await _firestore.collection('groups').doc(groupId).get();
    if (!doc.exists) return null;
    return GroupModel.fromFirestore(doc);
  }

  @override
  Future<String> createGroup(GroupEntity group) async {
    final model = GroupModel.fromEntity(group);
    final docRef = await _firestore.collection('groups').add(model.toFirestore());
    // Invite lookup doc: non-members may `get` it by code (they cannot list/read groups themselves).
    await _firestore.collection('group_invites').doc(group.inviteCode).set({
      'groupId': docRef.id,
      'createdBy': group.createdBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  @override
  Future<void> updateGroup(GroupEntity group) async {
    final model = GroupModel.fromEntity(group);
    await _firestore.collection('groups').doc(group.id).update(model.toFirestore());
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await _firestore.collection('groups').doc(groupId).delete();
  }

  @override
  Future<void> joinGroup(String inviteCode, String uid, String name, String email) async {
    final invite = await _firestore.collection('group_invites').doc(inviteCode.trim()).get();
    final groupId = invite.data()?['groupId'] as String?;
    if (!invite.exists || groupId == null) {
      throw Exception('Invalid invite code or group not found.');
    }

    // Non-members can't read the group yet, so append ourselves atomically without reading it.
    final newMember = GroupMemberModel(
      uid: uid,
      name: name,
      email: email,
      role: GroupRole.member,
      joinedAt: DateTime.now(),
    );
    await _firestore.collection('groups').doc(groupId).update({
      'memberUids': FieldValue.arrayUnion([uid]),
      'members': FieldValue.arrayUnion([newMember.toMap()]),
    });

    await addGroupActivity(
      GroupActivityEntity(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        groupId: groupId,
        actorUid: uid,
        actorName: name,
        type: ActivityType.memberJoined,
        description: '$name joined the group.',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Stream<List<GroupExpenseEntity>> watchGroupExpenses(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map<GroupExpenseEntity>((doc) => GroupExpenseModel.fromFirestore(doc)).toList());
  }

  @override
  Future<void> addGroupExpense(GroupExpenseEntity expense) async {
    final model = GroupExpenseModel.fromEntity(expense);
    await _firestore
        .collection('groups')
        .doc(expense.groupId)
        .collection('expenses')
        .doc(expense.id)
        .set(model.toFirestore());
  }

  @override
  Future<void> updateGroupExpense(GroupExpenseEntity expense) async {
    final model = GroupExpenseModel.fromEntity(expense);
    await _firestore
        .collection('groups')
        .doc(expense.groupId)
        .collection('expenses')
        .doc(expense.id)
        .update(model.toFirestore());
  }

  @override
  Future<void> deleteGroupExpense(String groupId, String expenseId) async {
    await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .doc(expenseId)
        .delete();
  }

  @override
  Stream<List<GroupActivityEntity>> watchGroupActivities(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('activities')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.map<GroupActivityEntity>((doc) => GroupActivityModel.fromFirestore(doc)).toList());
  }

  @override
  Future<void> addGroupActivity(GroupActivityEntity activity) async {
    final model = GroupActivityModel.fromEntity(activity);
    await _firestore
        .collection('groups')
        .doc(activity.groupId)
        .collection('activities')
        .doc(activity.id)
        .set(model.toFirestore());
  }

  @override
  Stream<List<SettlementTransactionEntity>> watchGroupSettlements(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('settlements')
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map<SettlementTransactionEntity>((doc) => SettlementTransactionModel.fromFirestore(doc)).toList());
  }

  @override
  Future<void> recordSettlement(SettlementTransactionEntity settlement) async {
    final model = SettlementTransactionModel.fromEntity(settlement);
    await _firestore
        .collection('groups')
        .doc(settlement.groupId)
        .collection('settlements')
        .doc(settlement.id)
        .set(model.toFirestore());
  }

  @override
  Stream<List<SharedFamilyBudgetEntity>> watchGroupBudgets(String groupId) {
    return _firestore
        .collection('groups')
        .doc(groupId)
        .collection('budgets')
        .snapshots()
        .map((snapshot) => snapshot.docs.map<SharedFamilyBudgetEntity>((doc) => SharedFamilyBudgetModel.fromFirestore(doc)).toList());
  }

  @override
  Future<void> setGroupBudget(SharedFamilyBudgetEntity budget) async {
    final model = SharedFamilyBudgetModel.fromEntity(budget);
    await _firestore
        .collection('groups')
        .doc(budget.groupId)
        .collection('budgets')
        .doc(budget.id)
        .set(model.toFirestore());
  }
}
