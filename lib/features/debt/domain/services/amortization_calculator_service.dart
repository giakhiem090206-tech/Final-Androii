import 'dart:math';
import '../entities/amortization_schedule_item.dart';
import '../entities/interest_type.dart';

class AmortizationCalculatorService {
  List<AmortizationScheduleItem> calculateSchedule({
    required double principal,
    required double annualInterestRate,
    required int termMonths,
    required InterestType interestType,
    required DateTime startDate,
  }) {
    if (principal <= 0 || termMonths <= 0) {
      return [];
    }

    final List<AmortizationScheduleItem> schedule = [];
    double currentBalance = principal;

    switch (interestType) {
      case InterestType.none:
        final monthlyPrincipal = principal / termMonths;
        for (int i = 1; i <= termMonths; i++) {
          final dueDate = DateTime(startDate.year, startDate.month + i, startDate.day);
          final beginningBalance = currentBalance;
          final payment = monthlyPrincipal;
          final principalAmount = monthlyPrincipal;
          const interestAmount = 0.0;
          currentBalance = max(0.0, beginningBalance - principalAmount);
          // Handle floating point rounding on last item
          final endingBalance = i == termMonths ? 0.0 : currentBalance;

          schedule.add(AmortizationScheduleItem(
            installmentNumber: i,
            dueDate: dueDate,
            beginningBalance: beginningBalance,
            payment: payment,
            principal: principalAmount,
            interest: interestAmount,
            endingBalance: endingBalance,
          ));
        }
        break;

      case InterestType.flat:
        final totalInterest = principal * (annualInterestRate / 100.0) * (termMonths / 12.0);
        final totalPayment = principal + totalInterest;
        final monthlyPayment = totalPayment / termMonths;
        final monthlyPrincipal = principal / termMonths;
        final monthlyInterest = totalInterest / termMonths;

        for (int i = 1; i <= termMonths; i++) {
          final dueDate = DateTime(startDate.year, startDate.month + i, startDate.day);
          final beginningBalance = currentBalance;
          currentBalance = max(0.0, beginningBalance - monthlyPrincipal);
          final endingBalance = i == termMonths ? 0.0 : currentBalance;

          schedule.add(AmortizationScheduleItem(
            installmentNumber: i,
            dueDate: dueDate,
            beginningBalance: beginningBalance,
            payment: monthlyPayment,
            principal: monthlyPrincipal,
            interest: monthlyInterest,
            endingBalance: endingBalance,
          ));
        }
        break;

      case InterestType.reducingBalance:
        final monthlyRate = annualInterestRate / 100.0 / 12.0;
        double monthlyPayment;
        if (monthlyRate > 0) {
          final powTerm = pow(1 + monthlyRate, termMonths);
          monthlyPayment = principal * (monthlyRate * powTerm) / (powTerm - 1);
        } else {
          monthlyPayment = principal / termMonths;
        }

        for (int i = 1; i <= termMonths; i++) {
          final dueDate = DateTime(startDate.year, startDate.month + i, startDate.day);
          final beginningBalance = currentBalance;
          final interestAmount = beginningBalance * monthlyRate;
          var principalAmount = monthlyPayment - interestAmount;

          if (i == termMonths || principalAmount > beginningBalance) {
            principalAmount = beginningBalance;
            monthlyPayment = principalAmount + interestAmount;
          }

          currentBalance = max(0.0, beginningBalance - principalAmount);
          final endingBalance = i == termMonths ? 0.0 : currentBalance;

          schedule.add(AmortizationScheduleItem(
            installmentNumber: i,
            dueDate: dueDate,
            beginningBalance: beginningBalance,
            payment: monthlyPayment,
            principal: principalAmount,
            interest: interestAmount,
            endingBalance: endingBalance,
          ));
        }
        break;
    }

    return schedule;
  }
}
