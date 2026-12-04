enum ActivityType {
  expenseAdded,
  expenseUpdated,
  memberJoined,
  settlementRecorded,
  budgetUpdated
}

class GroupActivityEntity {
  final String id;
  final String groupId;
  final String actorUid;
  final String actorName;
  final ActivityType type;
  final String description;
  final DateTime timestamp;

  const GroupActivityEntity({
    required this.id,
    required this.groupId,
    required this.actorUid,
    required this.actorName,
    required this.type,
    required this.description,
    required this.timestamp,
  });
}
