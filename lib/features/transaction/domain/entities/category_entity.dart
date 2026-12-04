import 'transaction_type.dart';

class CategoryEntity {
  final String id;
  final String name;
  final String icon;
  final String color; // Hex string e.g. '#FF5722'
  final TransactionType type;
  final String? parentId; // For sub-categories
  final bool isArchived;
  final bool isDefault;

  const CategoryEntity({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.type,
    this.parentId,
    this.isArchived = false,
    this.isDefault = false,
  });

  CategoryEntity copyWith({
    String? id,
    String? name,
    String? icon,
    String? color,
    TransactionType? type,
    String? parentId,
    bool? isArchived,
    bool? isDefault,
  }) {
    return CategoryEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      type: type ?? this.type,
      parentId: parentId ?? this.parentId,
      isArchived: isArchived ?? this.isArchived,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
