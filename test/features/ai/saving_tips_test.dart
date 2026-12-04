import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/ai/domain/services/personalized_saving_tips_service.dart';
import 'package:final_app/features/transaction/domain/entities/category_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';

void main() {
  final service = PersonalizedSavingTipsService();
  final now = DateTime(2026, 12, 20);
  const categories = [
    CategoryEntity(id: 'food', name: 'Ăn uống', icon: 'restaurant', color: '#FF5722', type: TransactionType.expense),
    CategoryEntity(id: 'shopping', name: 'Mua sắm', icon: 'shopping_bag', color: '#9C27B0', type: TransactionType.expense),
  ];

  TransactionEntity tx(String cat, double vnd, DateTime date, {TransactionType type = TransactionType.expense}) =>
      TransactionEntity(
        id: '${cat}_${date.millisecondsSinceEpoch}_$vnd',
        title: cat,
        amountMinor: (vnd * 100).round(),
        categoryId: cat,
        type: type,
        date: date,
      );

  test('No expenses this month -> onboarding tip only', () {
    final tips = service.buildTips(transactions: const [], categories: categories, now: now);
    expect(tips, hasLength(1));
    expect(tips.single.estimatedSaving, 0);
  });

  test('Category growth tip uses real amounts and saves half the increase', () {
    final tips = service.buildTips(
      transactions: [
        tx('food', 1000000, DateTime(2026, 11, 10)), // last month
        tx('food', 1500000, DateTime(2026, 12, 5)), // this month (+50 %)
        tx('shopping', 1400000, DateTime(2026, 12, 6)),
      ],
      categories: categories,
      now: now,
    );
    final growth = tips.firstWhere((t) => t.title.contains('Ăn uống'));
    expect(growth.title, contains('50%'));
    expect(growth.estimatedSaving, 250000); // (1.5M - 1.0M) / 2
  });

  test('Low savings rate tip closes the gap to 20 %', () {
    final tips = service.buildTips(
      transactions: [
        tx('salary', 10000000, DateTime(2026, 12, 1), type: TransactionType.income),
        tx('food', 5000000, DateTime(2026, 12, 2)),
        tx('shopping', 4000000, DateTime(2026, 12, 3)),
      ],
      categories: categories,
      now: now,
    );
    final rate = tips.firstWhere((t) => t.title.startsWith('Savings rate'));
    expect(rate.title, contains('10%'));
    expect(rate.estimatedSaving, 1000000); // target 2M saved, actual 1M
  });

  test('Five or more small purchases produce a small-purchase tip', () {
    final tips = service.buildTips(
      transactions: List.generate(6, (i) => tx('food', 30000, DateTime(2026, 12, 1 + i))),
      categories: categories,
      now: now,
    );
    final small = tips.firstWhere((t) => t.title.contains('small purchases'));
    expect(small.estimatedSaving, closeTo(60000, 0.01)); // 180k / 3
  });

  test('Different users get different tips (not hard-coded)', () {
    final a = service.buildTips(transactions: [tx('food', 50000, DateTime(2026, 12, 1))], now: now);
    final b = service.buildTips(
      transactions: [
        tx('shopping', 100000, DateTime(2026, 11, 1)),
        tx('shopping', 900000, DateTime(2026, 12, 1)),
      ],
      now: now,
    );
    expect(a.map((t) => t.title), isNot(equals(b.map((t) => t.title))));
  });
}
