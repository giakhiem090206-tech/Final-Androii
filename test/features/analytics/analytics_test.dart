import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_app/features/analytics/domain/entities/analytics_summary.dart';
import 'package:final_app/features/analytics/domain/entities/financial_feedback.dart';
import 'package:final_app/features/analytics/domain/services/aggregate_recalculator_service.dart';
import 'package:final_app/features/analytics/domain/services/export_report_service.dart';
import 'package:final_app/features/analytics/domain/services/financial_feedback_service.dart';
import 'package:final_app/features/transaction/domain/entities/category_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';

void main() {
  group('AggregateRecalculatorService Tests', () {
    late AggregateRecalculatorService recalculatorService;

    setUp(() {
      recalculatorService = AggregateRecalculatorService();
    });

    test('recalculateFromTransactions correctly aggregates monthly income and expenses', () {
      final sampleTransactions = [
        TransactionEntity(
          id: '1',
          title: 'Salary May',
          amountMinor: 30000000, // 300,000 VND
          type: TransactionType.income,
          categoryId: 'cat_income',
          date: DateTime(2025, 5, 1, 10, 0),
        ),
        TransactionEntity(
          id: '2',
          title: 'Groceries',
          amountMinor: 5000000, // 50,000 VND
          type: TransactionType.expense,
          categoryId: 'cat_food',
          date: DateTime(2025, 5, 2, 12, 30),
        ),
        TransactionEntity(
          id: '3',
          title: 'Restaurant',
          amountMinor: 3000000, // 30,000 VND
          type: TransactionType.expense,
          categoryId: 'cat_food',
          date: DateTime(2025, 5, 2, 19, 0),
        ),
        TransactionEntity(
          id: '4',
          title: 'Utilities',
          amountMinor: 2000000, // 20,000 VND
          type: TransactionType.expense,
          categoryId: 'cat_bills',
          date: DateTime(2025, 5, 10, 15, 0),
        ),
      ];

      final results = recalculatorService.recalculateFromTransactions(sampleTransactions);

      expect(results.containsKey('2025-05'), isTrue);
      final monthAgg = results['2025-05']!;

      expect(monthAgg.totalIncomeMinor, equals(30000000));
      expect(monthAgg.totalExpenseMinor, equals(10000000)); // 5M + 3M + 2M
      expect(monthAgg.netSavingsMinor, equals(20000000));
      expect(monthAgg.transactionCount, equals(4));

      // Category expenses breakdown
      expect(monthAgg.categoryExpensesMinor['cat_food'], equals(8000000));
      expect(monthAgg.categoryExpensesMinor['cat_bills'], equals(2000000));

      // Daily expenses breakdown
      expect(monthAgg.dailyExpensesMinor['2025-05-02'], equals(8000000));
      expect(monthAgg.dailyExpensesMinor['2025-05-10'], equals(2000000));
    });
  });

  group('FinancialFeedbackService Tests', () {
    late FinancialFeedbackService feedbackService;

    setUp(() {
      feedbackService = FinancialFeedbackService();
    });

    test('generates deficit warning when net savings is negative', () {
      final summary = AnalyticsSummary(
        totalIncomeMinor: 10000000,
        totalExpenseMinor: 15000000,
        netSavingsMinor: -5000000,
        savingsRate: -50.0,
        prevTotalIncomeMinor: 10000000,
        prevTotalExpenseMinor: 9000000,
        expenseChangePercentage: 66.7,
        incomeChangePercentage: 0.0,
        topCategories: [],
        totalTransactions: 5,
      );

      final feedback = feedbackService.generateFeedback(summary);

      expect(feedback.isNotEmpty, isTrue);
      final deficitItem = feedback.firstWhere((f) => f.id == 'rule_deficit');
      expect(deficitItem.severity, equals(FeedbackSeverity.danger));
      expect(deficitItem.title, contains('Deficit'));
    });

    test('generates low savings rate warning when savings rate < 10%', () {
      final summary = AnalyticsSummary(
        totalIncomeMinor: 10000000,
        totalExpenseMinor: 9500000,
        netSavingsMinor: 500000,
        savingsRate: 5.0,
        prevTotalIncomeMinor: 10000000,
        prevTotalExpenseMinor: 8000000,
        expenseChangePercentage: 18.75,
        incomeChangePercentage: 0.0,
        topCategories: [],
        totalTransactions: 3,
      );

      final feedback = feedbackService.generateFeedback(summary);
      final lowSavingsItem = feedback.firstWhere((f) => f.id == 'rule_low_savings');
      expect(lowSavingsItem.severity, equals(FeedbackSeverity.warning));
    });

    test('generates category surge warning when category spend jumps > 40%', () {
      final prevSummary = AnalyticsSummary(
        totalIncomeMinor: 20000000,
        totalExpenseMinor: 10000000,
        netSavingsMinor: 10000000,
        savingsRate: 50.0,
        prevTotalIncomeMinor: 0,
        prevTotalExpenseMinor: 0,
        expenseChangePercentage: 0.0,
        incomeChangePercentage: 0.0,
        topCategories: [
          const CategorySummary(
            categoryId: 'cat_shopping',
            categoryName: 'Shopping',
            icon: 'shopping',
            color: '#FF0000',
            totalMinor: 2000000,
            percentage: 20.0,
            transactionCount: 2,
          ),
        ],
        totalTransactions: 5,
      );

      final currentSummary = AnalyticsSummary(
        totalIncomeMinor: 20000000,
        totalExpenseMinor: 12000000,
        netSavingsMinor: 8000000,
        savingsRate: 40.0,
        prevTotalIncomeMinor: 20000000,
        prevTotalExpenseMinor: 10000000,
        expenseChangePercentage: 20.0,
        incomeChangePercentage: 0.0,
        topCategories: [
          const CategorySummary(
            categoryId: 'cat_shopping',
            categoryName: 'Shopping',
            icon: 'shopping',
            color: '#FF0000',
            totalMinor: 5000000, // +150% surge
            percentage: 41.6,
            transactionCount: 5,
          ),
        ],
        totalTransactions: 6,
      );

      final feedback = feedbackService.generateFeedback(currentSummary, prevSummary: prevSummary);
      final spikeItem = feedback.firstWhere((f) => f.id.startsWith('rule_category_spike'));
      expect(spikeItem.severity, equals(FeedbackSeverity.warning));
      expect(spikeItem.title, contains('Shopping'));
    });
  });

  group('ExportReportService Tests', () {
    late ExportReportService exportService;

    setUp(() {
      exportService = ExportReportService();
    });

    test('generatePdfReport produces non-empty Uint8List PDF bytes', () async {
      final summary = AnalyticsSummary(
        totalIncomeMinor: 20000000,
        totalExpenseMinor: 12000000,
        netSavingsMinor: 8000000,
        savingsRate: 40.0,
        prevTotalIncomeMinor: 20000000,
        prevTotalExpenseMinor: 10000000,
        expenseChangePercentage: 20.0,
        incomeChangePercentage: 0.0,
        topCategories: [
          const CategorySummary(
            categoryId: 'cat_food',
            categoryName: 'Food & Dining',
            icon: 'fastfood',
            color: '#4CAF50',
            totalMinor: 12000000,
            percentage: 100.0,
            transactionCount: 3,
          ),
        ],
        totalTransactions: 3,
      );

      final transactions = [
        TransactionEntity(
          id: 'tx1',
          title: 'Supermarket',
          amountMinor: 5000000,
          type: TransactionType.expense,
          categoryId: 'cat_food',
          date: DateTime(2025, 5, 10),
        ),
      ];

      final categoryMap = {
        'cat_food': const CategoryEntity(
          id: 'cat_food',
          name: 'Food & Dining',
          icon: 'fastfood',
          color: '#4CAF50',
          type: TransactionType.expense,
        ),
      };

      final pdfBytes = await exportService.generatePdfReport(
        title: 'Monthly Financial Report',
        periodName: 'May 2025',
        summary: summary,
        transactions: transactions,
        categoryMap: categoryMap,
      );

      expect(pdfBytes, isNotNull);
      expect(pdfBytes.isNotEmpty, isTrue);
      // PDF header magic bytes check (%PDF)
      final pdfHeader = String.fromCharCodes(pdfBytes.take(4));
      expect(pdfHeader, equals('%PDF'));
    });

    test('generateExcelReport produces non-empty Uint8List with 2 sheets', () {
      final summary = AnalyticsSummary(
        totalIncomeMinor: 20000000,
        totalExpenseMinor: 12000000,
        netSavingsMinor: 8000000,
        savingsRate: 40.0,
        prevTotalIncomeMinor: 20000000,
        prevTotalExpenseMinor: 10000000,
        expenseChangePercentage: 20.0,
        incomeChangePercentage: 0.0,
        topCategories: [
          const CategorySummary(
            categoryId: 'cat_food',
            categoryName: 'Food & Dining',
            icon: 'fastfood',
            color: '#4CAF50',
            totalMinor: 12000000,
            percentage: 100.0,
            transactionCount: 2,
          ),
        ],
        totalTransactions: 2,
      );

      final transactions = [
        TransactionEntity(
          id: 'tx1',
          title: 'Coffee',
          amountMinor: 500000,
          type: TransactionType.expense,
          categoryId: 'cat_food',
          date: DateTime(2025, 5, 1),
        ),
      ];

      final categoryMap = {
        'cat_food': const CategoryEntity(
          id: 'cat_food',
          name: 'Food & Dining',
          icon: 'fastfood',
          color: '#4CAF50',
          type: TransactionType.expense,
        ),
      };

      final excelBytes = exportService.generateExcelReport(
        transactions: transactions,
        summary: summary,
        categoryMap: categoryMap,
      );

      expect(excelBytes, isNotNull);
      expect(excelBytes.isNotEmpty, isTrue);

      // Decode generated excel workbook to verify sheet names
      final excel = Excel.decodeBytes(excelBytes);
      expect(excel.tables.containsKey('Transactions'), isTrue);
      expect(excel.tables.containsKey('Category Totals'), isTrue);
    });
  });
}
