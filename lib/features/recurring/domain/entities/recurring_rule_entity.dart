import 'recurring_frequency.dart';

class RecurringRuleEntity {
  final String id;
  final String title;
  final double amount;
  final String currency;
  final String? categoryId;
  final RecurringFrequency frequency;
  final DateTime nextDueDate;
  final bool autoCreateTransaction;
  final int reminderLeadDays;
  final bool isPaid;
  final String? userId;
  final DateTime? lastProcessedDate;

  const RecurringRuleEntity({
    required this.id,
    required this.title,
    required this.amount,
    this.currency = 'VND',
    this.categoryId,
    required this.frequency,
    required this.nextDueDate,
    this.autoCreateTransaction = false,
    this.reminderLeadDays = 1,
    this.isPaid = false,
    this.userId,
    this.lastProcessedDate,
  });

  RecurringRuleEntity copyWith({
    String? id,
    String? title,
    double? amount,
    String? currency,
    String? categoryId,
    RecurringFrequency? frequency,
    DateTime? nextDueDate,
    bool? autoCreateTransaction,
    int? reminderLeadDays,
    bool? isPaid,
    String? userId,
    DateTime? lastProcessedDate,
  }) {
    return RecurringRuleEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      categoryId: categoryId ?? this.categoryId,
      frequency: frequency ?? this.frequency,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      autoCreateTransaction: autoCreateTransaction ?? this.autoCreateTransaction,
      reminderLeadDays: reminderLeadDays ?? this.reminderLeadDays,
      isPaid: isPaid ?? this.isPaid,
      userId: userId ?? this.userId,
      lastProcessedDate: lastProcessedDate ?? this.lastProcessedDate,
    );
  }

  DateTime computeNextDueDateAfterPayment() {
    switch (frequency) {
      case RecurringFrequency.daily:
        return nextDueDate.add(const Duration(days: 1));
      case RecurringFrequency.weekly:
        return nextDueDate.add(const Duration(days: 7));
      case RecurringFrequency.monthly:
        return DateTime(nextDueDate.year, nextDueDate.month + 1, nextDueDate.day);
      case RecurringFrequency.yearly:
        return DateTime(nextDueDate.year + 1, nextDueDate.month, nextDueDate.day);
      case RecurringFrequency.custom:
        return nextDueDate.add(const Duration(days: 30));
    }
  }
}
