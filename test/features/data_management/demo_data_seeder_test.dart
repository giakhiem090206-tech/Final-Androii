import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/data_management/domain/services/demo_data_seeder.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';

void main() {
  final today = DateTime(2026, 12, 20);
  final txs = DemoDataSeeder.buildTransactions(today);

  test('Covers the current month and the 3 previous months', () {
    final months = txs.map((t) => DateTime(t.date.year, t.date.month)).toSet();
    expect(months, containsAll([DateTime(2026, 9), DateTime(2026, 10), DateTime(2026, 11), DateTime(2026, 12)]));
  });

  test('Never creates future transactions and ids are unique', () {
    expect(txs.every((t) => !t.date.isAfter(today)), isTrue);
    expect(txs.map((t) => t.id).toSet().length, txs.length);
  });

  test('Contains income, expenses and one large outlier', () {
    expect(txs.any((t) => t.type == TransactionType.income), isTrue);
    expect(txs.where((t) => t.type == TransactionType.expense).length, greaterThan(50));
    expect(txs.any((t) => t.amountMinor == 650000000), isTrue); // 6.500.000 ₫ watch
  });
}
