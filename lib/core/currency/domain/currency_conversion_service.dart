import 'dart:math' as math;
import 'currency_model.dart';

class CurrencyConversionService {
  /// Converts an amount in minor units from [fromCurrency] to [toCurrency]
  /// using [rateFromToBase] (exchange rate from source currency to base)
  /// and [rateToToBase] (exchange rate from target currency to base).
  /// Both rates represent 1 unit of currency in terms of the shared base currency.
  static int convertMinor({
    required int amountMinor,
    required Currency fromCurrency,
    required Currency toCurrency,
    required double rateFromToBase,
    required double rateToToBase,
  }) {
    if (fromCurrency.code == toCurrency.code) {
      return amountMinor;
    }

    // 1. Convert minor units of source to major units of source
    final double majorFrom = amountMinor / math.pow(10, fromCurrency.decimalPlaces);

    // 2. Convert major source units to base currency value
    final double baseValue = majorFrom * rateFromToBase;

    // 3. Convert base currency value to major units of target currency
    if (rateToToBase == 0.0) {
      throw ArgumentError('rateToToBase cannot be zero');
    }
    final double majorTo = baseValue / rateToToBase;

    // 4. Convert major target units to minor units with correct rounding
    final double minorToValue = majorTo * math.pow(10, toCurrency.decimalPlaces);
    return minorToValue.round();
  }
}
