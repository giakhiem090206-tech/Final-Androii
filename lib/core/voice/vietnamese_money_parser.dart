import 'dart:math' as math;

import '../../features/transaction/domain/entities/transaction_type.dart';
import '../../features/transaction/domain/usecases/suggest_category_use_case.dart';
import '../../features/transaction/domain/entities/category_entity.dart';
import '../../features/transaction/domain/entities/transaction_entity.dart';

class ParsedTransaction {
  final double amount;
  final String currency; // 'VND', 'USD', etc.
  final TransactionType type; // expense or income
  final DateTime date;
  final String rawText;
  final String note;
  final String? suggestedCategory;

  const ParsedTransaction({
    required this.amount,
    required this.currency,
    required this.type,
    required this.date,
    required this.rawText,
    required this.note,
    this.suggestedCategory,
  });
}

class VietnameseMoneyParser {
  static ParsedTransaction parse({
    required String text,
    List<CategoryEntity> categories = const [],
    List<TransactionEntity> recentTransactions = const [],
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final lowerText = text.toLowerCase().trim();

    // 1. Detect Currency
    String currency = 'VND';
    if (lowerText.contains('usd') || lowerText.contains('dollar') || lowerText.contains('dollars') || lowerText.contains(r'$')) {
      currency = 'USD';
    }

    // 2. Detect Intent (Income vs Expense)
    TransactionType type = TransactionType.expense;
    final incomeKeywords = ['lương', 'nhận', 'thu', 'salary', 'income', 'bonus', 'thưởng', 'được cho', 'bán', 'kiếm được'];
    for (final kw in incomeKeywords) {
      if (lowerText.contains(kw)) {
        type = TransactionType.income;
        break;
      }
    }

    // 3. Detect Relative Date
    DateTime date = now;
    if (lowerText.contains('hôm qua') || lowerText.contains('yesterday')) {
      date = now.subtract(const Duration(days: 1));
    } else if (lowerText.contains('ngày mai') || lowerText.contains('tomorrow')) {
      date = now.add(const Duration(days: 1));
    } else if (lowerText.contains('ngày kia')) {
      date = now.add(const Duration(days: 2));
    } else if (lowerText.contains('thứ 2 tuần trước') || lowerText.contains('thứ hai tuần trước') || lowerText.contains('last monday')) {
      date = _getPreviousWeekday(now, DateTime.monday);
    } else if (lowerText.contains('thứ 3 tuần trước') || lowerText.contains('thứ ba tuần trước') || lowerText.contains('last tuesday')) {
      date = _getPreviousWeekday(now, DateTime.tuesday);
    } else if (lowerText.contains('thứ 4 tuần trước') || lowerText.contains('last wednesday')) {
      date = _getPreviousWeekday(now, DateTime.wednesday);
    } else if (lowerText.contains('thứ 5 tuần trước') || lowerText.contains('last thursday')) {
      date = _getPreviousWeekday(now, DateTime.thursday);
    } else if (lowerText.contains('thứ 6 tuần trước') || lowerText.contains('last friday')) {
      date = _getPreviousWeekday(now, DateTime.friday);
    } else if (lowerText.contains('thứ 7 tuần trước') || lowerText.contains('last saturday')) {
      date = _getPreviousWeekday(now, DateTime.saturday);
    } else if (lowerText.contains('chủ nhật tuần trước') || lowerText.contains('last sunday')) {
      date = _getPreviousWeekday(now, DateTime.sunday);
    }

    // 4. Parse Amount & Multipliers
    double amount = _extractAmount(lowerText);

    // 5. Suggest Category using P5 suggester
    String? suggestedCategory;
    if (categories.isNotEmpty) {
      final suggester = SuggestCategoryUseCase();
      suggestedCategory = suggester.execute(
        query: text,
        recentTransactions: recentTransactions,
        categories: categories,
      );
    }

    return ParsedTransaction(
      amount: amount,
      currency: currency,
      type: type,
      date: date,
      rawText: text,
      note: text,
      suggestedCategory: suggestedCategory,
    );
  }

  static DateTime _getPreviousWeekday(DateTime now, int weekday) {
    int daysAgo = now.weekday - weekday;
    if (daysAgo <= 0) daysAgo += 7;
    daysAgo += 7; // previous week
    return now.subtract(Duration(days: daysAgo));
  }

  static double _extractAmount(String text) {
    bool hasRuoi = text.contains('rưỡi');

    final regex = RegExp(r'(\d+[\.,]?\d*)\s*(k|nghìn|ngàn|tr|triệu|củ|lít|tỷ|usd|dollar|dollars|\$)?');
    final matches = regex.allMatches(text);

    if (matches.isNotEmpty) {
      for (final match in matches) {
        final numStr = match.group(1)?.replaceAll(',', '.') ?? '0';
        final baseNum = double.tryParse(numStr) ?? 0.0;
        final multiplier = match.group(2)?.toLowerCase() ?? '';

        double factor = 1.0;
        if (multiplier == 'k' || multiplier == 'nghìn' || multiplier == 'ngàn') {
          factor = 1000.0;
        } else if (multiplier == 'tr' || multiplier == 'triệu' || multiplier == 'củ') {
          factor = 1000000.0;
        } else if (multiplier == 'lít') {
          factor = 100000.0;
        } else if (multiplier == 'tỷ') {
          factor = 1000000000.0;
        }

        double base = baseNum;
        if (hasRuoi && baseNum >= 1) {
          // "rưỡi" = half of the leading place value: "1 triệu rưỡi" = 1.5M, "50k rưỡi" = 55k.
          final placeValue = math.pow(10, baseNum.floor().toString().length - 1).toDouble();
          base += placeValue / 2;
        }
        final calculated = base * factor;
        if (calculated > 0) {
          return calculated;
        }
      }
    }

    return _parseVietnameseNumberWords(text) ?? 0.0;
  }

  /// Parses spelled-out Vietnamese amounts, e.g. "năm trăm nghìn" = 500,000,
  /// "hai triệu rưỡi" = 2,500,000, "mười lăm nghìn" = 15,000.
  static double? _parseVietnameseNumberWords(String text) {
    const digits = {
      'không': 0, 'một': 1, 'mốt': 1, 'hai': 2, 'ba': 3, 'bốn': 4, 'tư': 4,
      'năm': 5, 'lăm': 5, 'sáu': 6, 'bảy': 7, 'tám': 8, 'chín': 9,
    };
    const scales = {'nghìn': 1e3, 'ngàn': 1e3, 'triệu': 1e6, 'củ': 1e6, 'tỷ': 1e9};

    double total = 0;
    double section = 0; // value below the current scale word (< 1000)
    double current = 0; // last single digit read
    double lastScale = 1;
    bool found = false;

    for (final token in text.split(RegExp(r'\s+'))) {
      if (digits.containsKey(token)) {
        current = digits[token]!.toDouble();
        found = true;
      } else if (token == 'mười') {
        section += 10;
        found = true;
      } else if (token == 'mươi') {
        section += current * 10;
        current = 0;
      } else if (token == 'trăm') {
        section += current * 100;
        current = 0;
      } else if (scales.containsKey(token) && found) {
        final scale = scales[token]!;
        total += (section + current) * scale;
        section = 0;
        current = 0;
        lastScale = scale;
      } else if (token == 'rưỡi' && found) {
        total += lastScale / 2;
      }
    }
    total += section + current;
    return found && total > 0 ? total : null;
  }
}
