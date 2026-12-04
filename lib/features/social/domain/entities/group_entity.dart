import 'group_member_entity.dart';

enum GroupType { trip, project, household }

class GroupEntity {
  final String id;
  final String name;
  final String description;
  final GroupType type;
  final String currency;
  final String createdBy;
  final List<GroupMemberEntity> members;
  final List<String> memberUids;
  final DateTime createdAt;
  final String inviteCode;

  const GroupEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.currency,
    required this.createdBy,
    required this.members,
    required this.memberUids,
    required this.createdAt,
    required this.inviteCode,
  });

  GroupEntity copyWith({
    String? id,
    String? name,
    String? description,
    GroupType? type,
    String? currency,
    String? createdBy,
    List<GroupMemberEntity>? members,
    List<String>? memberUids,
    DateTime? createdAt,
    String? inviteCode,
  }) {
    return GroupEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      createdBy: createdBy ?? this.createdBy,
      members: members ?? this.members,
      memberUids: memberUids ?? this.memberUids,
      createdAt: createdAt ?? this.createdAt,
      inviteCode: inviteCode ?? this.inviteCode,
    );
  }
}
