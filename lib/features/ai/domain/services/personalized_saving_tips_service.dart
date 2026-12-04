import 'dart:math' as math;

import '../../../transaction/domain/entities/category_entity.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';

class SavingTipEntity {
  final String title;
  final String detail;
  final double estimatedSaving;
  final String currency;

  const SavingTipEntity({
    required this.title,
    required this.detail,
    required this.estimatedSaving,
    this.currency = 'VND',
  });

  factory SavingTipEntity.fromJson(Map<String, dynamic> json) {
    return SavingTipEntity(
      title: json['title'] as String? ?? 'Saving Tip',
      detail: json['detail'] as String? ?? '',
      estimatedSaving: (json['estimatedSaving'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'VND',
    );
  }
}

/// Builds saving tips from the user's *own* transactions (F27).
///
/// Rules (all amounts in VND, major units):
/// 1. Category growth – a category this month is >= 15 % above last month → save 50 % of the increase.
/// 2. Concentration – one category takes >= 40 % of this month's spending → trimming it by 10 %.
/// 3. Low savings rate – income this month but savings rate < 20 % → close the gap to the 50/30/20 target.
/// 4. Small purchases – >= 5 expenses under 100.000 ₫ this month → cut a third of them.
/// If there is not enough data, a single onboarding tip is returned.
class PersonalizedSavingTipsService {
  static const double _smallPurchase = 100000;

  List<SavingTipEntity> buildTips({
    required List<TransactionEntity> transactions,
    List<CategoryEntity> categories = const [],
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final monthStart = DateTime(today.year, today.month, 1);
    final prevStart = DateTime(today.year, today.month - 1, 1);

    String nameOf(String id) =>
        categories.where((c) => c.id == id).map((c) => c.name).firstOrNull ?? id;
    double major(TransactionEntity t) => t.amountMinor / 100.0;

    final thisMonth = transactions.where((t) => !t.date.isBefore(monthStart) && !t.isHidden).toList();
    final lastMonth = transactions
        .where((t) => !t.date.isBefore(prevStart) && t.date.isBefore(monthStart) && !t.isHidden)
        .toList();

    final expenses = thisMonth.where((t) => t.type == TransactionType.expense).toList();
    if (expenses.isEmpty) {
      return const [
        SavingTipEntity(
          title: 'Start tracking to get tips',
          detail: 'Record your expenses for a few days. Tips are calculated from your own spending, '
              'so they appear once there is data for this month.',
          estimatedSaving: 0,
        ),
      ];
    }

    Map<String, double> byCategory(Iterable<TransactionEntity> txs) {
      final m = <String, double>{};
      for (final t in txs.where((t) => t.type == TransactionType.expense)) {
        m[t.categoryId] = (m[t.categoryId] ?? 0) + major(t);
      }
      return m;
    }

    final current = byCategory(thisMonth);
    final previous = byCategory(lastMonth);
    final totalExpense = current.values.fold<double>(0, (a, b) => a + b);
    final income = thisMonth.where((t) => t.type == TransactionType.income).fold<double>(0, (a, t) => a + major(t));

    final tips = <SavingTipEntity>[];

    // 1. Category growth vs last month
    final growth = current.entries
        .where((e) => (previous[e.key] ?? 0) > 0 && e.value >= previous[e.key]! * 1.15)
        .toList()
      ..sort((a, b) => (b.value - previous[b.key]!).compareTo(a.value - previous[a.key]!));
    if (growth.isNotEmpty) {
      final e = growth.first;
      final prev = previous[e.key]!;
      final pct = ((e.value - prev) / prev * 100).round();
      tips.add(SavingTipEntity(
        title: '${nameOf(e.key)} is up $pct%',
        detail: 'You spent ${_vnd(e.value)} on ${nameOf(e.key)} this month vs ${_vnd(prev)} last month. '
            'Bringing it halfway back saves the amount shown.',
        estimatedSaving: (e.value - prev) / 2,
      ));
    }

    // 2. Concentration in a single category
    final top = current.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final share = totalExpense > 0 ? top.value / totalExpense : 0;
    if (share >= 0.4 && current.length > 1) {
      tips.add(SavingTipEntity(
        title: '${nameOf(top.key)} dominates your spending',
        detail: '${nameOf(top.key)} is ${(share * 100).round()}% of this month\'s expenses (${_vnd(top.value)}). '
            'A 10% cut there has the biggest effect.',
        estimatedSaving: top.value * 0.1,
      ));
    }

    // 3. Savings rate against the 50/30/20 rule
    if (income > 0) {
      final savingsRate = (income - totalExpense) / income;
      if (savingsRate < 0.2) {
        tips.add(SavingTipEntity(
          title: 'Savings rate ${(savingsRate * 100).round()}% (target 20%)',
          detail: 'Income ${_vnd(income)}, expenses ${_vnd(totalExpense)} this month. '
              'Try the 50/30/20 planner to set Needs/Wants/Savings budgets.',
          estimatedSaving: math.max(0, income * 0.2 - (income - totalExpense)),
        ));
      }
    }

    // 4. Many small purchases
    final small = expenses.where((t) => major(t) < _smallPurchase).toList();
    if (small.length >= 5) {
      final sum = small.fold<double>(0, (a, t) => a + major(t));
      tips.add(SavingTipEntity(
        title: '${small.length} small purchases add up',
        detail: 'Purchases under ${_vnd(_smallPurchase)} total ${_vnd(sum)} this month. '
            'Skipping one in three would save the amount shown.',
        estimatedSaving: sum / 3,
      ));
    }

    if (tips.isEmpty) {
      tips.add(SavingTipEntity(
        title: 'Spending looks balanced',
        detail: 'No category grew sharply and no single category dominates. '
            'Keep a budget for ${nameOf(top.key)}, your largest category (${_vnd(top.value)}).',
        estimatedSaving: 0,
      ));
    }
    return tips;
  }

  /// Kept async for the cloud (Gemini) variant; the on-device rules above are used offline.
  Future<List<SavingTipEntity>> getPersonalizedTips({
    required List<TransactionEntity> transactions,
    List<CategoryEntity> categories = const [],
  }) async =>
      buildTips(transactions: transactions, categories: categories);

  static String _vnd(double v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0 && s[i - 1] != '-') buf.write('.');
      buf.write(s[i]);
    }
    return '$buf ₫';
  }
}
