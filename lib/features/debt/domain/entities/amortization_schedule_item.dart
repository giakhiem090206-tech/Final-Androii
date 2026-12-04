class AmortizationScheduleItem {
  final int installmentNumber;
  final DateTime dueDate;
  final double beginningBalance;
  final double payment;
  final double principal;
  final double interest;
  final double endingBalance;

  const AmortizationScheduleItem({
    required this.installmentNumber,
    required this.dueDate,
    required this.beginningBalance,
    required this.payment,
    required this.principal,
    required this.interest,
    required this.endingBalance,
  });
}
