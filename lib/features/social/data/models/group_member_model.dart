import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/group_member_entity.dart';

class GroupMemberModel extends GroupMemberEntity {
  const GroupMemberModel({
    required super.uid,
    required super.name,
    required super.email,
    required super.role,
    required super.joinedAt,
  });

  factory GroupMemberModel.fromEntity(GroupMemberEntity entity) {
    return GroupMemberModel(
      uid: entity.uid,
      name: entity.name,
      email: entity.email,
      role: entity.role,
      joinedAt: entity.joinedAt,
    );
  }

  factory GroupMemberModel.fromMap(Map<String, dynamic> map) {
    return GroupMemberModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: (map['role'] == 'owner') ? GroupRole.owner : GroupRole.member,
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role == GroupRole.owner ? 'owner' : 'member',
      'joinedAt': Timestamp.fromDate(joinedAt),
    };
  }
}
