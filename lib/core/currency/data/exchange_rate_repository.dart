import 'exchange_rate_data_source.dart';

class ExchangeRateRepository {
  final ExchangeRateDataSource _dataSource;

  ExchangeRateRepository(this._dataSource);

  Future<Map<String, double>> getLatestRates() async {
    return await _dataSource.getLatestRates();
  }

  DateTime? getLastUpdated() {
    return _dataSource.getLastUpdated();
  }

  Future<double> getRate(String currencyCode, String baseCurrencyCode) async {
    final rates = await getLatestRates();
    final rateToUsd = rates[currencyCode.toUpperCase()] ?? 1.0;
    final baseToUsd = rates[baseCurrencyCode.toUpperCase()] ?? 1.0;

    if (baseToUsd == 0) return rateToUsd;
    return rateToUsd / baseToUsd;
  }
}
