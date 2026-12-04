import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:final_app/features/budget/domain/entities/budget_entity.dart';
import 'package:final_app/features/budget/domain/entities/budget_period.dart';
import 'package:final_app/features/budget/domain/services/budget_calculation_service.dart';
import 'package:final_app/features/budget/domain/services/budget_notification_service.dart';
import 'package:final_app/features/budget/domain/services/budget_503020_service.dart';
import 'package:final_app/features/recurring/domain/entities/recurring_rule_entity.dart';
import 'package:final_app/features/recurring/domain/entities/recurring_frequency.dart';
import 'package:final_app/features/recurring/domain/services/recurring_scheduler_service.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Budget Calculation & Rollover Tests', () {
    final service = BudgetCalculationService();

    final startDate = DateTime.now().subtract(const Duration(days: 5));
    final endDate = DateTime.now().add(const Duration(days: 5));

    final budget = BudgetEntity(
      id: 'b1',
      categoryId: 'Food',
      limitAmount: 1000000,
      currency: 'VND',
      period: BudgetPeriod.monthly,
      startDate: startDate,
      endDate: endDate,
      rolloverUnused: true,
    );

    final transactions = [
      TransactionEntity(
        title: 'Test expense',
        id: 't1',
        amountMinor: 30000000, // 300,000 VND
        currency: 'VND',
        type: TransactionType.expense,
        categoryId: 'Food',
        date: DateTime.now(),
      ),
      TransactionEntity(
        title: 'Test expense',
        id: 't2',
        amountMinor: 20000000, // 200,000 VND
        currency: 'VND',
        type: TransactionType.expense,
        categoryId: 'Food',
        date: DateTime.now(),
      ),
      TransactionEntity(
        title: 'Test expense',
        id: 't3',
        amountMinor: 10000000, // 100,000 VND (Shopping - should be ignored)
        currency: 'VND',
        type: TransactionType.expense,
        categoryId: 'Shopping',
        date: DateTime.now(),
      ),
    ];

    test('Budget calculation computes spent, remaining, % used, and safe to spend per day correctly', () {
      final summary = service.calculateSummary(
        budget: budget,
        transactions: transactions,
        rolloverAmount: 0.0,
      );

      expect(summary.spentAmount, 500000.0);
      expect(summary.remainingAmount, 500000.0);
      expect(summary.percentageUsed, 50.0);
      expect(summary.statusColor, BudgetStatusColor.green);
      expect(summary.safeToSpendPerDay, greaterThan(0.0));
    });

    test('Budget rollover adds unused amount from previous period to effective limit', () {
      final summaryWithRollover = service.calculateSummary(
        budget: budget, // rolloverUnused = true
        transactions: transactions,
        rolloverAmount: 200000.0,
      );

      expect(summaryWithRollover.rolloverAmount, 200000.0);
      expect(summaryWithRollover.totalLimit, 1200000.0);
      expect(summaryWithRollover.remainingAmount, 700000.0);
    });

    test('Color coding status thresholds (Green < 80%, Amber 80-99%, Red >= 100%)', () {
      // 85% used -> Amber
      final amberBudget = budget.copyWith(limitAmount: 500000);
      final amberTx = [
        TransactionEntity(
          title: 'Test expense',
          id: 't_amber',
          amountMinor: 42500000, // 425,000 VND out of 500,000 VND (85%)
          currency: 'VND',
          type: TransactionType.expense,
          categoryId: 'Food',
          date: DateTime.now(),
        ),
      ];

      final amberSummary = service.calculateSummary(
        budget: amberBudget,
        transactions: amberTx,
      );
      expect(amberSummary.statusColor, BudgetStatusColor.amber);

      // 105% used -> Red
      final redTx = [
        TransactionEntity(
          title: 'Test expense',
          id: 't_red',
          amountMinor: 55000000, // 550,000 VND out of 500,000 VND (110%)
          currency: 'VND',
          type: TransactionType.expense,
          categoryId: 'Food',
          date: DateTime.now(),
        ),
      ];
      final redSummary = service.calculateSummary(
        budget: amberBudget,
        transactions: redTx,
      );
      expect(redSummary.statusColor, BudgetStatusColor.red);
      expect(redSummary.adjustmentProposals.isNotEmpty, true);
    });
  });

  group('Budget Threshold Notification Firing Tests', () {
    test('Notification threshold check flags prefs key on threshold reach', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final summary100 = BudgetSummary(
        budget: BudgetEntity(
          id: 'test_b',
          limitAmount: 100000,
          period: BudgetPeriod.monthly,
          startDate: DateTime(2025, 1, 1),
          endDate: DateTime(2025, 1, 31),
        ),
        spentAmount: 100000,
        rolloverAmount: 0,
        totalLimit: 100000,
        remainingAmount: 0,
        percentageUsed: 100.0,
        remainingDays: 10,
        safeToSpendPerDay: 0,
        statusColor: BudgetStatusColor.red,
        adjustmentProposals: [],
      );

      await BudgetNotificationService.checkAndNotifyThresholds(
        summary: summary100,
        prefs: prefs,
      );

      final key100 = 'budget_alert_100_test_b_2025-01-01T00:00:00.000_2025-01-31T00:00:00.000';
      expect(prefs.getBool(key100), true);
    });
  });

  group('50/30/20 Financial Rule Mapper Tests', () {
    test('Calculates 50% Needs, 30% Wants, 20% Savings accurately', () {
      final plan = FiftyThirtyTwentyPlan.fromIncome(20000000); // 20M VND
      expect(plan.needsAmount, 10000000.0);
      expect(plan.wantsAmount, 6000000.0);
      expect(plan.savingsAmount, 4000000.0);

      final budgets = plan.createBudgets(
        currency: 'VND',
        startDate: DateTime(2025, 1, 1),
        endDate: DateTime(2025, 1, 31),
      );

      expect(budgets.length, 3);
      expect(budgets[0].limitAmount, 10000000.0);
      expect(budgets[1].limitAmount, 6000000.0);
      expect(budgets[2].limitAmount, 4000000.0);
    });
  });

  group('Recurring Payments & Scheduler Service Tests', () {
    final scheduler = RecurringSchedulerService();

    test('Next due date advancement for frequencies', () {
      final baseDate = DateTime(2025, 3, 1);

      final dailyRule = RecurringRuleEntity(
        id: 'r1',
        title: 'Daily Coffee',
        amount: 30000,
        frequency: RecurringFrequency.daily,
        nextDueDate: baseDate,
      );
      expect(dailyRule.computeNextDueDateAfterPayment(), DateTime(2025, 3, 2));

      final weeklyRule = RecurringRuleEntity(
        id: 'r2',
        title: 'Weekly Gym',
        amount: 150000,
        frequency: RecurringFrequency.weekly,
        nextDueDate: baseDate,
      );
      expect(weeklyRule.computeNextDueDateAfterPayment(), DateTime(2025, 3, 8));

      final monthlyRule = RecurringRuleEntity(
        id: 'r3',
        title: 'Netflix Subscription',
        amount: 260000,
        frequency: RecurringFrequency.monthly,
        nextDueDate: baseDate,
      );
      expect(monthlyRule.computeNextDueDateAfterPayment(), DateTime(2025, 4, 1));

      final yearlyRule = RecurringRuleEntity(
        id: 'r4',
        title: 'Domain Name',
        amount: 300000,
        frequency: RecurringFrequency.yearly,
        nextDueDate: baseDate,
      );
      expect(yearlyRule.computeNextDueDateAfterPayment(), DateTime(2026, 3, 1));
    });

    test('SMS Test mode feature flag toggling and simulation', () async {
      scheduler.smsTestModeEnabled = true;
      final testRes = await scheduler.sendSmsReminder(
        phoneNumber: '+84900000000',
        message: 'Your bill is due',
      );
      expect(testRes['status'], 'simulated_test_mode');
      expect(testRes['costIncurred'], contains('\$0.00'));

      scheduler.smsTestModeEnabled = false;
      final liveRes = await scheduler.sendSmsReminder(
        phoneNumber: '+84900000000',
        message: 'Your bill is due',
      );
      expect(liveRes['status'], 'sent_via_carrier_gateway');
    });

    test('SendGrid Cloud Function blueprint email payload generation', () async {
      final payload = await scheduler.sendEmailReminder(
        recipientEmail: 'test@example.com',
        billTitle: 'Electricity Bill',
        amount: 500000,
        currency: 'VND',
        dueDate: DateTime(2025, 5, 10),
      );

      expect(payload['to'], 'test@example.com');
      expect(payload['templateId'], 'd-sendgrid-bill-reminder-template');
      expect(payload['dynamicTemplateData']['billTitle'], 'Electricity Bill');
      expect(payload['dynamicTemplateData']['amount'], 500000);
    });
  });
}
