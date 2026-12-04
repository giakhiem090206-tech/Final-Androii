enum GroupRole { owner, member }

class GroupMemberEntity {
  final String uid;
  final String name;
  final String email;
  final GroupRole role;
  final DateTime joinedAt;

  const GroupMemberEntity({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.joinedAt,
  });

  GroupMemberEntity copyWith({
    String? uid,
    String? name,
    String? email,
    GroupRole? role,
    DateTime? joinedAt,
  }) {
    return GroupMemberEntity(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }
}
