import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/debt/domain/services/amortization_calculator_service.dart';
import 'package:final_app/features/debt/domain/entities/interest_type.dart';

void main() {
  group('AmortizationCalculatorService Tests', () {
    final calculator = AmortizationCalculatorService();

    test('Reducing balance amortization calculation test', () {
      final schedule = calculator.calculateSchedule(
        principal: 12000.0,
        annualInterestRate: 12.0, // 1% per month
        termMonths: 12,
        interestType: InterestType.reducingBalance,
        startDate: DateTime(2023, 1, 1),
      );

      expect(schedule.length, 12);
      expect(schedule.first.beginningBalance, 12000.0);
      expect(schedule.last.endingBalance, 0.0);

      // Verify first month interest and principal
      // Month 1 interest = 12000 * 0.01 = 120.0
      expect(schedule[0].interest, closeTo(120.0, 0.01));
      expect(schedule[0].beginningBalance - schedule[0].principal, schedule[0].endingBalance);
    });

    test('Flat rate amortization calculation test', () {
      final schedule = calculator.calculateSchedule(
        principal: 10000.0,
        annualInterestRate: 10.0,
        termMonths: 10,
        interestType: InterestType.flat,
        startDate: DateTime(2023, 1, 1),
      );

      expect(schedule.length, 10);
      expect(schedule.first.beginningBalance, 10000.0);
      expect(schedule.last.endingBalance, 0.0);

      // Total interest = 10000 * 0.10 * (10/12) = 833.333
      // Monthly interest = 83.333
      expect(schedule[0].interest, closeTo(83.33, 0.1));
      expect(schedule[0].principal, 1000.0);
    });

    test('None interest amortization calculation test', () {
      final schedule = calculator.calculateSchedule(
        principal: 6000.0,
        annualInterestRate: 0.0,
        termMonths: 6,
        interestType: InterestType.none,
        startDate: DateTime(2023, 1, 1),
      );

      expect(schedule.length, 6);
      expect(schedule[0].principal, 1000.0);
      expect(schedule[0].interest, 0.0);
      expect(schedule.last.endingBalance, 0.0);
    });
  });
}
