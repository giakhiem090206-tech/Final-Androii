import '../entities/amortization_schedule_item.dart';
import '../entities/debt_entity.dart';
import '../services/amortization_calculator_service.dart';

class CalculateAmortizationUseCase {
  final AmortizationCalculatorService calculatorService;

  CalculateAmortizationUseCase(this.calculatorService);

  List<AmortizationScheduleItem> call(DebtEntity debt) {
    return calculatorService.calculateSchedule(
      principal: debt.principal,
      annualInterestRate: debt.interestRate,
      termMonths: debt.termMonths,
      interestType: debt.interestType,
      startDate: debt.startDate,
    );
  }
}
