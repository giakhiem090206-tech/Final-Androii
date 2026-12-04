import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/core/voice/vietnamese_money_parser.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';
import 'package:final_app/features/transaction/domain/entities/category_entity.dart';

void main() {
  group('VietnameseMoneyParser Unit Tests (30+ tests)', () {
    final categories = const [
      CategoryEntity(id: 'food', name: 'Food & Dining', icon: 'restaurant', color: '#FF5722', type: TransactionType.expense),
      CategoryEntity(id: 'transport', name: 'Transport', icon: 'directions_car', color: '#2196F3', type: TransactionType.expense),
      CategoryEntity(id: 'salary', name: 'Salary', icon: 'payments', color: '#8BC34A', type: TransactionType.income),
      CategoryEntity(id: 'shopping', name: 'Shopping', icon: 'shopping_cart', color: '#E91E63', type: TransactionType.expense),
      CategoryEntity(id: 'bills', name: 'Bills', icon: 'bolt', color: '#FFC107', type: TransactionType.expense),
    ];

    test('1. Parse 50k', () {
      final res = VietnameseMoneyParser.parse(text: 'Ăn phở 50k');
      expect(res.amount, 50000.0);
      expect(res.currency, 'VND');
      expect(res.type, TransactionType.expense);
    });

    test('2. Parse 100 ngàn', () {
      final res = VietnameseMoneyParser.parse(text: 'Mua sách 100 ngàn');
      expect(res.amount, 100000.0);
    });

    test('3. Parse 200 nghìn', () {
      final res = VietnameseMoneyParser.parse(text: 'Gửi xe 200 nghìn');
      expect(res.amount, 200000.0);
    });

    test('4. Parse 1.5 triệu', () {
      final res = VietnameseMoneyParser.parse(text: 'Mua áo 1.5 triệu');
      expect(res.amount, 1500000.0);
    });

    test('5. Parse 1 triệu rưỡi', () {
      final res = VietnameseMoneyParser.parse(text: 'Tiền nhà 1 triệu rưỡi');
      expect(res.amount, 1500000.0);
    });

    test('6. Parse 2 tr', () {
      final res = VietnameseMoneyParser.parse(text: 'Đi chơi 2 tr');
      expect(res.amount, 2000000.0);
    });

    test('7. Parse 3 củ', () {
      final res = VietnameseMoneyParser.parse(text: 'Mua điện thoại 3 củ');
      expect(res.amount, 3000000.0);
    });

    test('8. Parse 2 lít', () {
      final res = VietnameseMoneyParser.parse(text: 'Tiền xăng 2 lít');
      expect(res.amount, 200000.0);
    });

    test('9. Parse 5 dollars', () {
      final res = VietnameseMoneyParser.parse(text: 'Coffee 5 dollars');
      expect(res.amount, 5.0);
      expect(res.currency, 'USD');
    });

    test('10. Parse 10 USD', () {
      final res = VietnameseMoneyParser.parse(text: 'App sub 10 USD');
      expect(res.amount, 10.0);
      expect(res.currency, 'USD');
    });

    test('11. Parse hôm nay date', () {
      final refDate = DateTime(2025, 5, 10);
      final res = VietnameseMoneyParser.parse(text: 'Ăn 50k hôm nay', referenceDate: refDate);
      expect(res.date, refDate);
    });

    test('12. Parse hôm qua date', () {
      final refDate = DateTime(2025, 5, 10);
      final res = VietnameseMoneyParser.parse(text: 'Ăn 50k hôm qua', referenceDate: refDate);
      expect(res.date, DateTime(2025, 5, 9));
    });

    test('13. Parse ngày mai date', () {
      final refDate = DateTime(2025, 5, 10);
      final res = VietnameseMoneyParser.parse(text: 'Ăn 50k ngày mai', referenceDate: refDate);
      expect(res.date, DateTime(2025, 5, 11));
    });

    test('14. Parse ngày kia date', () {
      final refDate = DateTime(2025, 5, 10);
      final res = VietnameseMoneyParser.parse(text: 'Ăn 50k ngày kia', referenceDate: refDate);
      expect(res.date, DateTime(2025, 5, 12));
    });

    test('15. Income intent detection: nhận lương', () {
      final res = VietnameseMoneyParser.parse(text: 'Nhận lương 15 triệu');
      expect(res.type, TransactionType.income);
      expect(res.amount, 15000000.0);
    });

    test('16. Expense intent detection: ăn phở', () {
      final res = VietnameseMoneyParser.parse(text: 'Ăn phở 50k');
      expect(res.type, TransactionType.expense);
    });

    test('17. Category suggestion: grab', () {
      final res = VietnameseMoneyParser.parse(text: 'Đi grab 50k', categories: categories);
      expect(res.suggestedCategory, 'transport');
    });

    test('18. Category suggestion: coffee', () {
      final res = VietnameseMoneyParser.parse(text: 'Highlands coffee 45k', categories: categories);
      expect(res.suggestedCategory, 'food');
    });

    test('19. Category suggestion: siêu thị', () {
      final res = VietnameseMoneyParser.parse(text: 'Mua siêu thị winmart 500k', categories: categories);
      expect(res.suggestedCategory, 'shopping');
    });

    test('20. Category suggestion: điện', () {
      final res = VietnameseMoneyParser.parse(text: 'Đóng tiền điện 1 triệu', categories: categories);
      expect(res.suggestedCategory, 'bills');
    });

    test('21. Category suggestion: lương', () {
      final res = VietnameseMoneyParser.parse(text: 'Lương tháng 20 triệu', categories: categories);
      expect(res.suggestedCategory, 'salary');
    });

    test('22. Parse 50k rưỡi', () {
      final res = VietnameseMoneyParser.parse(text: '50k rưỡi');
      expect(res.amount, 55000.0);
    });

    test('23. Parse hai triệu', () {
      final res = VietnameseMoneyParser.parse(text: 'hai triệu');
      expect(res.amount, 2000000.0);
    });

    test('24. Parse năm trăm nghìn', () {
      final res = VietnameseMoneyParser.parse(text: 'năm trăm nghìn');
      expect(res.amount, 500000.0);
    });

    test('25. Parse thứ 2 tuần trước', () {
      final refDate = DateTime(2025, 5, 14); // Wednesday
      final res = VietnameseMoneyParser.parse(text: 'thứ 2 tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.monday);
    });

    test('26. Parse thứ 3 tuần trước', () {
      final refDate = DateTime(2025, 5, 14);
      final res = VietnameseMoneyParser.parse(text: 'thứ 3 tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.tuesday);
    });

    test('27. Parse thứ 4 tuần trước', () {
      final refDate = DateTime(2025, 5, 14);
      final res = VietnameseMoneyParser.parse(text: 'thứ 4 tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.wednesday);
    });

    test('28. Parse thứ 5 tuần trước', () {
      final refDate = DateTime(2025, 5, 14);
      final res = VietnameseMoneyParser.parse(text: 'thứ 5 tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.thursday);
    });

    test('29. Parse thứ 6 tuần trước', () {
      final refDate = DateTime(2025, 5, 14);
      final res = VietnameseMoneyParser.parse(text: 'thứ 6 tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.friday);
    });

    test('30. Parse thứ 7 tuần trước', () {
      final refDate = DateTime(2025, 5, 14);
      final res = VietnameseMoneyParser.parse(text: 'thứ 7 tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.saturday);
    });

    test('31. Parse chủ nhật tuần trước', () {
      final refDate = DateTime(2025, 5, 14);
      final res = VietnameseMoneyParser.parse(text: 'chủ nhật tuần trước 100k', referenceDate: refDate);
      expect(res.date.weekday, DateTime.sunday);
    });

    test('32. Parse 1 tỷ', () {
      final res = VietnameseMoneyParser.parse(text: 'Mua đất 1 tỷ');
      expect(res.amount, 1000000000.0);
    });

    test('33. Parse empty string edge case', () {
      final res = VietnameseMoneyParser.parse(text: '');
      expect(res.amount, 0.0);
    });
  });
}
