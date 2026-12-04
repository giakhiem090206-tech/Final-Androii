import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/exchange_rate_data_source.dart';
import '../../data/exchange_rate_repository.dart';
import '../../domain/currency_conversion_service.dart';
import '../../../theme/theme_provider.dart'; // provides sharedPreferencesProvider

final exchangeRateDataSourceProvider = Provider<ExchangeRateDataSource>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ExchangeRateDataSource(prefs: prefs);
});

final exchangeRateRepositoryProvider = Provider<ExchangeRateRepository>((ref) {
  final dataSource = ref.watch(exchangeRateDataSourceProvider);
  return ExchangeRateRepository(dataSource);
});

// Base currency provider (persisted in SharedPreferences)
final baseCurrencyProvider = StateNotifierProvider<BaseCurrencyNotifier, String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return BaseCurrencyNotifier(prefs);
});

class BaseCurrencyNotifier extends StateNotifier<String> {
  final SharedPreferences _prefs;
  static const String _key = 'base_currency_code';

  BaseCurrencyNotifier(this._prefs) : super(_prefs.getString(_key) ?? 'VND');

  Future<void> setBaseCurrency(String code) async {
    state = code;
    await _prefs.setString(_key, code);
  }
}

// Display currency provider for F06 (flexible currency switching in UI/reports)
final displayCurrencyProvider = StateNotifierProvider<DisplayCurrencyNotifier, String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return DisplayCurrencyNotifier(prefs);
});

class DisplayCurrencyNotifier extends StateNotifier<String> {
  final SharedPreferences _prefs;
  static const String _key = 'display_currency_code';

  DisplayCurrencyNotifier(this._prefs) : super(_prefs.getString(_key) ?? 'VND');

  Future<void> setDisplayCurrency(String code) async {
    state = code;
    await _prefs.setString(_key, code);
  }
}

// Latest exchange rates provider
final exchangeRatesProvider = FutureProvider<Map<String, double>>((ref) async {
  final repository = ref.watch(exchangeRateRepositoryProvider);
  return await repository.getLatestRates();
});

// Rates last updated provider
final ratesLastUpdatedProvider = Provider<DateTime?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final millis = prefs.getInt('exchange_rate_last_updated');
  if (millis == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(millis);
});

// Currency conversion service provider
final currencyConversionServiceProvider = Provider<CurrencyConversionService>((ref) {
  return CurrencyConversionService();
});
