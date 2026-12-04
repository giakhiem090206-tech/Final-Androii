import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/tag_entity.dart';

class TagModel extends TagEntity {
  const TagModel({
    required super.id,
    required super.name,
    super.color,
    super.isArchived,
  });

  factory TagModel.fromEntity(TagEntity entity) {
    return TagModel(
      id: entity.id,
      name: entity.name,
      color: entity.color,
      isArchived: entity.isArchived,
    );
  }

  TagEntity toEntity() {
    return TagEntity(
      id: id,
      name: name,
      color: color,
      isArchived: isArchived,
    );
  }

  factory TagModel.fromJson(Map<String, dynamic> json) {
    return TagModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      color: json['color'] as String?,
      isArchived: json['isArchived'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'isArchived': isArchived,
    };
  }

  factory TagModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return TagModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
