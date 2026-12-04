import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../entities/budget_entity.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';

class BudgetSummary {
  final BudgetEntity budget;
  final double spentAmount;
  final double rolloverAmount;
  final double totalLimit;
  final double remainingAmount;
  final double percentageUsed;
  final int remainingDays;
  final double safeToSpendPerDay;
  final BudgetStatusColor statusColor;
  final List<String> adjustmentProposals;

  const BudgetSummary({
    required this.budget,
    required this.spentAmount,
    required this.rolloverAmount,
    required this.totalLimit,
    required this.remainingAmount,
    required this.percentageUsed,
    required this.remainingDays,
    required this.safeToSpendPerDay,
    required this.statusColor,
    required this.adjustmentProposals,
  });
}

enum BudgetStatusColor {
  green, // < 80%
  amber, // 80% - 99%
  red;   // >= 100%

  Color toColor() {
    switch (this) {
      case BudgetStatusColor.green:
        return Colors.green;
      case BudgetStatusColor.amber:
        return Colors.orange;
      case BudgetStatusColor.red:
        return Colors.red;
    }
  }
}

class BudgetCalculationService {
  static String _money(double v, String currency) =>
      CurrencyFormatter.format(v.round(), currencyCode: currency);

  BudgetSummary calculateSummary({
    required BudgetEntity budget,
    required List<TransactionEntity> transactions,
    double rolloverAmount = 0.0,
    Map<String, double> exchangeRates = const {},
  }) {
    // 1. Filter transactions matching budget category and date range
    double spent = 0.0;
    for (final tx in transactions) {
      if (tx.type != TransactionType.expense) continue;
      if (tx.isHidden) continue;

      // Date check (inclusive of start and end day)
      if (tx.date.isBefore(budget.startDate) || tx.date.isAfter(budget.endDate.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1)))) {
        continue;
      }

      // Category check (if categoryId is specified)
      if (budget.categoryId != null && budget.categoryId!.isNotEmpty && tx.categoryId != budget.categoryId) {
        continue;
      }

      double txAmountMajor = tx.amountMinor / 100.0;

      // Currency conversion if needed
      if (tx.currency != budget.currency && exchangeRates.isNotEmpty) {
        final rateFromToBase = exchangeRates[tx.currency] ?? 1.0;
        final rateToToBase = exchangeRates[budget.currency] ?? 1.0;
        if (rateToToBase > 0) {
          final baseValue = txAmountMajor * rateFromToBase;
          txAmountMajor = baseValue / rateToToBase;
        }
      }

      spent += txAmountMajor;
    }

    final effectiveRollover = budget.rolloverUnused ? rolloverAmount : 0.0;
    final totalLimit = budget.limitAmount + effectiveRollover;
    final remainingAmount = totalLimit - spent;
    final percentageUsed = totalLimit > 0 ? (spent / totalLimit) * 100 : (spent > 0 ? 100.0 : 0.0);

    final now = DateTime.now();
    final remainingDays = math.max(1, budget.endDate.difference(now).inDays + 1);
    final safeToSpendPerDay = math.max(0.0, remainingAmount / remainingDays);

    BudgetStatusColor statusColor;
    if (percentageUsed >= 100.0) {
      statusColor = BudgetStatusColor.red;
    } else if (percentageUsed >= 80.0) {
      statusColor = BudgetStatusColor.amber;
    } else {
      statusColor = BudgetStatusColor.green;
    }

    final List<String> proposals = [];
    if (percentageUsed >= 100.0) {
      proposals.add('Budget exceeded! Stop non-essential expenses immediately for this period.');
      proposals.add('Consider reallocating funds from under-used budgets.');
    } else if (percentageUsed >= 80.0) {
      proposals.add('Budget is at risk (${percentageUsed.toStringAsFixed(1)}% used). Reduce daily spend to ${_money(safeToSpendPerDay, budget.currency)}.');
      proposals.add('Postpone planned non-urgent purchases until the next period.');
    } else {
      proposals.add('Budget pacing is healthy. Safe to spend ${_money(safeToSpendPerDay, budget.currency)} per day.');
    }

    return BudgetSummary(
      budget: budget,
      spentAmount: spent,
      rolloverAmount: effectiveRollover,
      totalLimit: totalLimit,
      remainingAmount: remainingAmount,
      percentageUsed: percentageUsed,
      remainingDays: remainingDays,
      safeToSpendPerDay: safeToSpendPerDay,
      statusColor: statusColor,
      adjustmentProposals: proposals,
    );
  }

  List<String> proposeAdjustments({
    required List<BudgetSummary> summaries,
  }) {
    final List<String> globalProposals = [];
    final overBudget = summaries.where((s) => s.statusColor == BudgetStatusColor.red).toList();
    final underUsed = summaries.where((s) => s.percentageUsed < 50.0).toList();

    if (overBudget.isNotEmpty && underUsed.isNotEmpty) {
      for (final over in overBudget) {
        for (final under in underUsed) {
          if (under.remainingAmount > 0) {
            globalProposals.add('Reallocate ${math.min(over.spentAmount - over.totalLimit, under.remainingAmount).toStringAsFixed(2)} from ${under.budget.categoryId ?? 'General'} to ${over.budget.categoryId ?? 'General'}.');
          }
        }
      }
    }
    if (globalProposals.isEmpty) {
      globalProposals.add('All active budgets are currently within healthy thresholds.');
    }
    return globalProposals;
  }
}
