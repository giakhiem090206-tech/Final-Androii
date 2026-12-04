import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/analytics_period_switcher.dart';
import '../widgets/analytics_summary_cards.dart';
import '../widgets/category_expense_pie_chart.dart';
import '../widgets/spending_bar_chart.dart';
import '../widgets/income_vs_expense_chart.dart';
import '../widgets/net_savings_trend_chart.dart';
import '../widgets/financial_feedback_section.dart';
import '../widgets/export_report_dialog.dart';
import '../widgets/transaction_drilldown_sheet.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics & Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Export Statement & Reports',
            onPressed: () => ExportReportDialog.show(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // 1. Period Switcher
            const AnalyticsPeriodSwitcher(),
            const SizedBox(height: 16),

            // 2. Summary Cards (Income, Expense, Savings Rate, Top 3 Categories, Changes)
            const AnalyticsSummaryCards(),
            const SizedBox(height: 16),

            // 3. Category Expenses Donut / Pie Chart (Interactive Drill-down)
            CategoryExpensePieChart(
              onCategoryTap: (categoryId) {
                TransactionDrilldownSheet.show(context, categoryId: categoryId);
              },
            ),
            const SizedBox(height: 16),

            // 4. Daily Spending Bar Chart (Interactive Drill-down)
            SpendingBarChart(
              onDaySelected: (date) {
                TransactionDrilldownSheet.show(context, filterDate: date);
              },
            ),
            const SizedBox(height: 16),

            // 5. Income vs Expense History Chart (Grouped Bar Chart for 6-12 months)
            const IncomeVsExpenseChart(),
            const SizedBox(height: 16),

            // 6. Net Savings Trend Line Chart
            const NetSavingsTrendChart(),
            const SizedBox(height: 16),

            // 7. Rule-based Financial Feedback & Insights Block
            const FinancialFeedbackSection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
