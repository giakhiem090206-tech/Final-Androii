import 'package:intl/intl.dart';

class CurrencyFormatter {
  /// Formats minor/major units into localized currency string.
  /// If currencyCode is 'VND', formats as integer grouping with ' ₫'.
  /// Otherwise formats with currency symbol/code.
  static String format(num amount, {String currencyCode = 'VND', String locale = 'vi_VN'}) {
    if (currencyCode == 'VND') {
      final formatter = NumberFormat('#,###', 'vi_VN');
      return '${formatter.format(amount)} ₫';
    } else {
      final formatter = NumberFormat.currency(
        locale: locale,
        name: currencyCode,
      );
      return formatter.format(amount);
    }
  }
}
