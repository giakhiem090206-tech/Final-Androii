class TagEntity {
  final String id;
  final String name;
  final String? color;
  final bool isArchived;

  const TagEntity({
    required this.id,
    required this.name,
    this.color,
    this.isArchived = false,
  });

  TagEntity copyWith({
    String? id,
    String? name,
    String? color,
    bool? isArchived,
  }) {
    return TagEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
