import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/transaction/domain/entities/category_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_entity.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';
import 'package:final_app/features/transaction/domain/usecases/suggest_category_use_case.dart';
import 'package:final_app/core/utils/currency_formatter.dart';

void main() {
  group('SuggestCategoryUseCase Unit Tests', () {
    late SuggestCategoryUseCase suggestCategoryUseCase;
    late List<CategoryEntity> categories;

    setUp(() {
      suggestCategoryUseCase = SuggestCategoryUseCase();
      categories = const [
        CategoryEntity(id: 'food', name: 'Food & Dining', icon: 'restaurant', color: '#FF5722', type: TransactionType.expense),
        CategoryEntity(id: 'transport', name: 'Transport', icon: 'directions_car', color: '#2196F3', type: TransactionType.expense),
        CategoryEntity(id: 'salary', name: 'Salary', icon: 'payments', color: '#8BC34A', type: TransactionType.income),
      ];
    });

    test('Keyword matching: "grab" should suggest Transport', () {
      final suggestion = suggestCategoryUseCase.execute(
        query: 'Grab bike ride',
        recentTransactions: [],
        categories: categories,
      );
      expect(suggestion, 'transport');
    });

    test('Keyword matching: "highlands coffee" should suggest Food', () {
      final suggestion = suggestCategoryUseCase.execute(
        query: 'Highlands Coffee iced tea',
        recentTransactions: [],
        categories: categories,
      );
      expect(suggestion, 'food');
    });

    test('Keyword matching: "lương tháng 5" should suggest Salary', () {
      final suggestion = suggestCategoryUseCase.execute(
        query: 'Lương tháng 5',
        recentTransactions: [],
        categories: categories,
      );
      expect(suggestion, 'salary');
    });

    test('History-based learning: matching recent transaction payee/note', () {
      final recentTransactions = [
        TransactionEntity(
          id: '1',
          title: 'Custom Store',
          amountMinor: 500000,
          categoryId: 'food',
          type: TransactionType.expense,
          date: DateTime.now(),
          note: 'Custom Store Lunch',
        ),
      ];

      final suggestion = suggestCategoryUseCase.execute(
        query: 'Custom Store',
        recentTransactions: recentTransactions,
        categories: categories,
      );
      expect(suggestion, 'food');
    });
  });

  group('CurrencyFormatter Unit Tests', () {
    test('Format VND currency correctly', () {
      final formatted = CurrencyFormatter.format(150000, currencyCode: 'VND', locale: 'vi_VN');
      expect(formatted.contains('150.000'), true);
      expect(formatted.contains('₫'), true);
    });

    test('Format zero amount VND', () {
      final formatted = CurrencyFormatter.format(0, currencyCode: 'VND', locale: 'vi_VN');
      expect(formatted.contains('0'), true);
      expect(formatted.contains('₫'), true);
    });
  });
}
