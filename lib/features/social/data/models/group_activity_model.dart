import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/group_activity_entity.dart';

class GroupActivityModel extends GroupActivityEntity {
  const GroupActivityModel({
    required super.id,
    required super.groupId,
    required super.actorUid,
    required super.actorName,
    required super.type,
    required super.description,
    required super.timestamp,
  });

  factory GroupActivityModel.fromEntity(GroupActivityEntity entity) {
    return GroupActivityModel(
      id: entity.id,
      groupId: entity.groupId,
      actorUid: entity.actorUid,
      actorName: entity.actorName,
      type: entity.type,
      description: entity.description,
      timestamp: entity.timestamp,
    );
  }

  factory GroupActivityModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    ActivityType t = ActivityType.expenseAdded;
    final tStr = data['type'] as String? ?? 'expenseAdded';
    if (tStr == 'expenseUpdated') t = ActivityType.expenseUpdated;
    if (tStr == 'memberJoined') t = ActivityType.memberJoined;
    if (tStr == 'settlementRecorded') t = ActivityType.settlementRecorded;
    if (tStr == 'budgetUpdated') t = ActivityType.budgetUpdated;

    return GroupActivityModel(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      actorUid: data['actorUid'] ?? '',
      actorName: data['actorName'] ?? '',
      type: t,
      description: data['description'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'actorUid': actorUid,
      'actorName': actorName,
      'type': type.name,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
