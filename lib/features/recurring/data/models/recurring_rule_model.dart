import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/recurring_rule_entity.dart';
import '../../domain/entities/recurring_frequency.dart';

class RecurringRuleModel extends RecurringRuleEntity {
  const RecurringRuleModel({
    required super.id,
    required super.title,
    required super.amount,
    super.currency,
    super.categoryId,
    required super.frequency,
    required super.nextDueDate,
    super.autoCreateTransaction,
    super.reminderLeadDays,
    super.isPaid,
    super.userId,
    super.lastProcessedDate,
  });

  factory RecurringRuleModel.fromEntity(RecurringRuleEntity entity) {
    return RecurringRuleModel(
      id: entity.id,
      title: entity.title,
      amount: entity.amount,
      currency: entity.currency,
      categoryId: entity.categoryId,
      frequency: entity.frequency,
      nextDueDate: entity.nextDueDate,
      autoCreateTransaction: entity.autoCreateTransaction,
      reminderLeadDays: entity.reminderLeadDays,
      isPaid: entity.isPaid,
      userId: entity.userId,
      lastProcessedDate: entity.lastProcessedDate,
    );
  }

  RecurringRuleEntity toEntity() {
    return RecurringRuleEntity(
      id: id,
      title: title,
      amount: amount,
      currency: currency,
      categoryId: categoryId,
      frequency: frequency,
      nextDueDate: nextDueDate,
      autoCreateTransaction: autoCreateTransaction,
      reminderLeadDays: reminderLeadDays,
      isPaid: isPaid,
      userId: userId,
      lastProcessedDate: lastProcessedDate,
    );
  }

  factory RecurringRuleModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return RecurringRuleModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'VND',
      categoryId: json['categoryId'] as String?,
      frequency: RecurringFrequency.fromJson(json['frequency'] as String? ?? 'monthly'),
      nextDueDate: parseDate(json['nextDueDate']),
      autoCreateTransaction: json['autoCreateTransaction'] as bool? ?? false,
      reminderLeadDays: json['reminderLeadDays'] as int? ?? 1,
      isPaid: json['isPaid'] as bool? ?? false,
      userId: json['userId'] as String?,
      lastProcessedDate: json['lastProcessedDate'] != null ? parseDate(json['lastProcessedDate']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'currency': currency,
      'categoryId': categoryId,
      'frequency': frequency.toJson(),
      'nextDueDate': Timestamp.fromDate(nextDueDate),
      'autoCreateTransaction': autoCreateTransaction,
      'reminderLeadDays': reminderLeadDays,
      'isPaid': isPaid,
      'userId': userId,
      'lastProcessedDate': lastProcessedDate != null ? Timestamp.fromDate(lastProcessedDate!) : null,
    };
  }

  factory RecurringRuleModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return RecurringRuleModel.fromJson({
      ...data,
      'id': doc.id,
    });
  }
}
