import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/transaction_entity.dart';
import '../../domain/entities/transaction_source.dart';
import '../../domain/entities/transaction_type.dart';

class TransactionModel extends TransactionEntity {
  const TransactionModel({
    required super.id,
    required super.title,
    required super.amountMinor,
    super.currency,
    required super.categoryId,
    super.subcategoryId,
    super.tagIds,
    super.isHidden,
    super.source,
    required super.type,
    required super.date,
    super.note,
    super.payee,
  });

  factory TransactionModel.fromEntity(TransactionEntity entity) {
    return TransactionModel(
      id: entity.id,
      title: entity.title,
      amountMinor: entity.amountMinor,
      currency: entity.currency,
      categoryId: entity.categoryId,
      subcategoryId: entity.subcategoryId,
      tagIds: entity.tagIds,
      isHidden: entity.isHidden,
      source: entity.source,
      type: entity.type,
      date: entity.date,
      note: entity.note,
      payee: entity.payee,
    );
  }

  TransactionEntity toEntity() {
    return TransactionEntity(
      id: id,
      title: title,
      amountMinor: amountMinor,
      currency: currency,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      tagIds: tagIds,
      isHidden: isHidden,
      source: source,
      type: type,
      date: date,
      note: note,
      payee: payee,
    );
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    final dateField = json['date'];
    if (dateField is Timestamp) {
      parsedDate = dateField.toDate();
    } else if (dateField is String) {
      parsedDate = DateTime.tryParse(dateField) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return TransactionModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amountMinor: json['amountMinor'] as int? ?? 0,
      currency: json['currency'] as String? ?? 'VND',
      categoryId: json['categoryId'] as String? ?? '',
      subcategoryId: json['subcategoryId'] as String?,
      tagIds: (json['tagIds'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      isHidden: json['isHidden'] as bool? ?? false,
      source: TransactionSource.fromJson(json['source'] as String? ?? 'manual'),
      type: TransactionType.fromJson(json['type'] as String? ?? 'expense'),
      date: parsedDate,
      note: json['note'] as String?,
      payee: json['payee'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amountMinor': amountMinor,
      'currency': currency,
      'categoryId': categoryId,
      'subcategoryId': subcategoryId,
      'tagIds': tagIds,
      'isHidden': isHidden,
      'source': source.toJson(),
      'type': type.toJson(),
      'date': Timestamp.fromDate(date),
      'note': note,
      'payee': payee,
    };
  }

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return TransactionModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
