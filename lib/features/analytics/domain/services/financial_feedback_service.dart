import '../entities/financial_feedback.dart';
import '../entities/analytics_summary.dart';

class FinancialFeedbackService {
  /// Evaluates financial rules based on the current summary and generates actionable insights.
  List<FinancialFeedback> generateFeedback(AnalyticsSummary currentSummary, {AnalyticsSummary? prevSummary}) {
    final List<FinancialFeedback> list = [];

    // Rule 1: Savings Rate / Deficit Rule
    if (currentSummary.netSavingsMinor < 0) {
      final deficitMajor = (currentSummary.netSavingsMinor.abs() / 100.0).toStringAsFixed(0);
      list.add(FinancialFeedback(
        id: 'rule_deficit',
        title: 'Deficit Spending Warning',
        observation: 'Your total expenses exceeded income by $deficitMajor this period.',
        actionableAdvice: 'Pause non-essential discretionary purchases and prioritize essential bill payments.',
        severity: FeedbackSeverity.danger,
      ));
    } else if (currentSummary.totalIncomeMinor > 0 && currentSummary.savingsRate < 10.0) {
      list.add(FinancialFeedback(
        id: 'rule_low_savings',
        title: 'Low Savings Rate (${currentSummary.savingsRate.toStringAsFixed(1)}%)',
        observation: 'You saved less than 10% of your total income during this period.',
        actionableAdvice: 'Aim to automate transfers to savings as soon as income is received (Pay Yourself First).',
        severity: FeedbackSeverity.warning,
      ));
    } else if (currentSummary.savingsRate >= 30.0) {
      list.add(FinancialFeedback(
        id: 'rule_high_savings',
        title: 'Strong Savings Rate (${currentSummary.savingsRate.toStringAsFixed(1)}%)',
        observation: 'Excellent work saving over 30% of your earnings this period!',
        actionableAdvice: 'Consider putting extra surplus toward high-yield savings or accelerating debt payoff.',
        severity: FeedbackSeverity.success,
      ));
    } else {
      list.add(FinancialFeedback(
        id: 'rule_healthy_savings',
        title: 'Healthy Savings Rate (${currentSummary.savingsRate.toStringAsFixed(1)}%)',
        observation: 'Your current savings rate is on track within the recommended 10-25% target range.',
        actionableAdvice: 'Maintain your current spending discipline to build up your emergency fund.',
        severity: FeedbackSeverity.info,
      ));
    }

    // Rule 2: Category Expense Surge vs Previous Period (> 40% increase)
    bool foundSpike = false;
    if (prevSummary != null && prevSummary.topCategories.isNotEmpty) {
      final prevMap = {for (var c in prevSummary.topCategories) c.categoryId: c.totalMinor};
      for (final cat in currentSummary.topCategories) {
        final prevAmount = prevMap[cat.categoryId] ?? 0;
        if (prevAmount > 0 && cat.totalMinor > prevAmount * 1.4) {
          final spikePct = ((cat.totalMinor - prevAmount) / prevAmount * 100).toStringAsFixed(0);
          list.add(FinancialFeedback(
            id: 'rule_category_spike_${cat.categoryId}',
            title: '${cat.categoryName} Spending Surge (+${spikePct}%)',
            observation: 'Expenses in ${cat.categoryName} jumped by ${spikePct}% compared to the previous period.',
            actionableAdvice: 'Review recent purchases in ${cat.categoryName} for subscription price hikes or unexpected fees.',
            severity: FeedbackSeverity.warning,
          ));
          foundSpike = true;
          break; // Take the top spike
        }
      }
    }

    if (!foundSpike) {
      // Fallback Rule 2: Dominant Top Category (> 40% of total expenses)
      if (currentSummary.topCategories.isNotEmpty) {
        final topCat = currentSummary.topCategories.first;
        if (topCat.percentage > 40.0) {
          list.add(FinancialFeedback(
            id: 'rule_dominant_category',
            title: '${topCat.categoryName} Dominates Spending',
            observation: '${topCat.categoryName} accounts for ${topCat.percentage.toStringAsFixed(0)}% of your total expenses.',
            actionableAdvice: 'Consider setting a dedicated budget threshold for ${topCat.categoryName} to prevent budget drain.',
            severity: FeedbackSeverity.warning,
          ));
        } else {
          list.add(FinancialFeedback(
            id: 'rule_balanced_categories',
            title: 'Balanced Category Distribution',
            observation: 'Your largest expense category (${topCat.categoryName}) is well within 40% of total spend.',
            actionableAdvice: 'Keep tracking expenses regularly to maintain a balanced allocation across categories.',
            severity: FeedbackSeverity.info,
          ));
        }
      }
    }

    // Rule 3: Expense-to-Income Margin Check
    if (currentSummary.totalIncomeMinor > 0) {
      final spendingRatio = (currentSummary.totalExpenseMinor / currentSummary.totalIncomeMinor) * 100;
      if (spendingRatio > 85.0 && spendingRatio <= 100.0) {
        list.add(FinancialFeedback(
          id: 'rule_tight_margin',
          title: 'Tight Cash Flow Buffer (${spendingRatio.toStringAsFixed(0)}% Spent)',
          observation: 'You are using ${spendingRatio.toStringAsFixed(0)}% of your income, leaving little emergency buffer.',
          actionableAdvice: 'Try reducing flexible expenses by 5-10% to create a safer financial buffer.',
          severity: FeedbackSeverity.warning,
        ));
      } else if (currentSummary.expenseChangePercentage > 20.0) {
        list.add(FinancialFeedback(
          id: 'rule_expense_growth',
          title: 'Period-over-Period Spend Growth (+${currentSummary.expenseChangePercentage.toStringAsFixed(0)}%)',
          observation: 'Total expenses increased by ${currentSummary.expenseChangePercentage.toStringAsFixed(0)}% vs last period.',
          actionableAdvice: 'Compare this month\'s line items with last month to catch lifestyle creep early.',
          severity: FeedbackSeverity.warning,
        ));
      } else {
        list.add(FinancialFeedback(
          id: 'rule_stable_spending',
          title: 'Disciplined Spending Habit',
          observation: 'Your spending level remains stable with manageable overall fluctuation.',
          actionableAdvice: 'Regularly review your recurring subscriptions to eliminate unused services.',
          severity: FeedbackSeverity.info,
        ));
      }
    } else {
      list.add(FinancialFeedback(
        id: 'rule_no_income',
        title: 'No Income Recorded',
        observation: 'No income entries were logged for this selected time frame.',
        actionableAdvice: 'Log salary, freelance, or other income to enable full financial ratio tracking.',
        severity: FeedbackSeverity.info,
      ));
    }

    return list.take(3).toList();
  }
}
