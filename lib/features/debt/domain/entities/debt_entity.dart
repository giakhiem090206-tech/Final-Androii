import 'debt_direction.dart';
import 'interest_type.dart';
import 'debt_status.dart';

class DebtEntity {
  final String id;
  final String title;
  final String counterparty;
  final DebtDirection direction;
  final double principal;
  final String currency;
  final double interestRate; // Annual interest rate in percentage (e.g., 12.0 for 12%)
  final InterestType interestType;
  final DateTime startDate;
  final int termMonths;
  final DateTime dueDate;
  final DebtStatus status;
  final double remainingBalance;
  final String? note;
  final String? userId;

  const DebtEntity({
    required this.id,
    required this.title,
    required this.counterparty,
    required this.direction,
    required this.principal,
    this.currency = 'VND',
    required this.interestRate,
    required this.interestType,
    required this.startDate,
    required this.termMonths,
    required this.dueDate,
    required this.status,
    required this.remainingBalance,
    this.note,
    this.userId,
  });

  DebtEntity copyWith({
    String? id,
    String? title,
    String? counterparty,
    DebtDirection? direction,
    double? principal,
    String? currency,
    double? interestRate,
    InterestType? interestType,
    DateTime? startDate,
    int? termMonths,
    DateTime? dueDate,
    DebtStatus? status,
    double? remainingBalance,
    String? note,
    String? userId,
  }) {
    return DebtEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      counterparty: counterparty ?? this.counterparty,
      direction: direction ?? this.direction,
      principal: principal ?? this.principal,
      currency: currency ?? this.currency,
      interestRate: interestRate ?? this.interestRate,
      interestType: interestType ?? this.interestType,
      startDate: startDate ?? this.startDate,
      termMonths: termMonths ?? this.termMonths,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      remainingBalance: remainingBalance ?? this.remainingBalance,
      note: note ?? this.note,
      userId: userId ?? this.userId,
    );
  }
}
