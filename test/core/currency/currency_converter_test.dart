import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/core/currency/domain/currency_model.dart';
import 'package:final_app/core/currency/domain/currency_conversion_service.dart';

void main() {
  group('Multi-Currency Model & Conversion Unit Tests', () {
    test('Currency.fromCode returns correct currency or defaults to VND', () {
      final vnd = Currency.fromCode('VND');
      expect(vnd.code, 'VND');
      expect(vnd.decimalPlaces, 0);
      expect(vnd.symbol, '₫');

      final usd = Currency.fromCode('USD');
      expect(usd.code, 'USD');
      expect(usd.decimalPlaces, 2);
      expect(usd.symbol, '\$');

      final unknown = Currency.fromCode('XYZ');
      expect(unknown.code, 'VND');
    });

    test('CurrencyConversionService converts USD (2 decimals) to VND (0 decimals) correctly', () {
      final usd = Currency.fromCode('USD');
      final vnd = Currency.fromCode('VND');

      // 100.00 USD (10000 cents) at rate 1 USD = 25000 VND
      final convertedVndMinor = CurrencyConversionService.convertMinor(
        amountMinor: 10000, // $100.00
        fromCurrency: usd,
        toCurrency: vnd,
        rateFromToBase: 25000.0,
        rateToToBase: 1.0,
      );

      expect(convertedVndMinor, 2500000); // 2,500,000 VND
    });

    test('CurrencyConversionService converts VND (0 decimals) to USD (2 decimals) with rounding', () {
      final usd = Currency.fromCode('USD');
      final vnd = Currency.fromCode('VND');

      // 123456 VND at rate 1 USD = 25000 VND
      // 123456 / 25000 = 4.93824 USD -> 493.824 cents -> rounds to 494 cents ($4.94)
      final convertedUsdCents = CurrencyConversionService.convertMinor(
        amountMinor: 123456, // 123,456 VND
        fromCurrency: vnd,
        toCurrency: usd,
        rateFromToBase: 1.0,
        rateToToBase: 25000.0,
      );

      expect(convertedUsdCents, 494);
    });

    test('CurrencyConversionService preserves historical rateToBase accuracy between EUR and USD', () {
      final eur = Currency.fromCode('EUR'); // 2 decimals
      final usd = Currency.fromCode('USD'); // 2 decimals

      // Suppose historical rates: EUR = 1.08 USD, USD = 1.0 USD (relative to USD base)
      final convertedUsdCents = CurrencyConversionService.convertMinor(
        amountMinor: 5000, // €50.00
        fromCurrency: eur,
        toCurrency: usd,
        rateFromToBase: 1.08, // 1 EUR = 1.08 USD
        rateToToBase: 1.0,  // 1 USD = 1.00 USD
      );

      // 50 * 1.08 = 54.00 USD = 5400 cents
      expect(convertedUsdCents, 5400);
    });

    test('CurrencyConversionService returns same amount when currencies match', () {
      final usd = Currency.fromCode('USD');
      final amount = CurrencyConversionService.convertMinor(
        amountMinor: 1250,
        fromCurrency: usd,
        toCurrency: usd,
        rateFromToBase: 1.0,
        rateToToBase: 1.0,
      );
      expect(amount, 1250);
    });
  });
}
