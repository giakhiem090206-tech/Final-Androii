import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/group_entity.dart';
import '../../domain/entities/group_member_entity.dart';
import 'group_member_model.dart';

class GroupModel extends GroupEntity {
  const GroupModel({
    required super.id,
    required super.name,
    required super.description,
    required super.type,
    required super.currency,
    required super.createdBy,
    required super.members,
    required super.memberUids,
    required super.createdAt,
    required super.inviteCode,
  });

  factory GroupModel.fromEntity(GroupEntity entity) {
    return GroupModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      type: entity.type,
      currency: entity.currency,
      createdBy: entity.createdBy,
      members: entity.members.map<GroupMemberEntity>((m) => GroupMemberModel.fromEntity(m)).toList(),
      memberUids: entity.memberUids,
      createdAt: entity.createdAt,
      inviteCode: entity.inviteCode,
    );
  }

  factory GroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final membersList = (data['members'] as List<dynamic>? ?? [])
        .map<GroupMemberEntity>((m) => GroupMemberModel.fromMap(m as Map<String, dynamic>))
        .toList();

    GroupType t = GroupType.trip;
    final typeStr = data['type'] as String? ?? 'trip';
    if (typeStr == 'project') t = GroupType.project;
    if (typeStr == 'household') t = GroupType.household;

    return GroupModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      type: t,
      currency: data['currency'] ?? 'VND',
      createdBy: data['createdBy'] ?? '',
      members: membersList,
      memberUids: List<String>.from(data['memberUids'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      inviteCode: data['inviteCode'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'type': type.name,
      'currency': currency,
      'createdBy': createdBy,
      'members': members.map((m) => (m as GroupMemberModel).toMap()).toList(),
      'memberUids': memberUids,
      'createdAt': Timestamp.fromDate(createdAt),
      'inviteCode': inviteCode,
    };
  }
}
