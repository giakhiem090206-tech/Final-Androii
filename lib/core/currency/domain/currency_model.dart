class Currency {
  final String code;
  final String name;
  final String symbol;
  final int decimalPlaces;

  const Currency({
    required this.code,
    required this.name,
    required this.symbol,
    required this.decimalPlaces,
  });

  static const List<Currency> supportedCurrencies = [
    Currency(code: 'VND', name: 'Vietnamese Dong', symbol: '₫', decimalPlaces: 0),
    Currency(code: 'USD', name: 'US Dollar', symbol: '\$', decimalPlaces: 2),
    Currency(code: 'EUR', name: 'Euro', symbol: '€', decimalPlaces: 2),
    Currency(code: 'JPY', name: 'Japanese Yen', symbol: '¥', decimalPlaces: 0),
    Currency(code: 'GBP', name: 'British Pound', symbol: '£', decimalPlaces: 2),
    Currency(code: 'AUD', name: 'Australian Dollar', symbol: 'A\$', decimalPlaces: 2),
    Currency(code: 'CAD', name: 'Canadian Dollar', symbol: 'C\$', decimalPlaces: 2),
    Currency(code: 'SGD', name: 'Singapore Dollar', symbol: 'S\$', decimalPlaces: 2),
    Currency(code: 'THB', name: 'Thai Baht', symbol: '฿', decimalPlaces: 2),
  ];

  static Currency fromCode(String code) {
    return supportedCurrencies.firstWhere(
      (c) => c.code.toUpperCase() == code.toUpperCase(),
      orElse: () => const Currency(code: 'VND', name: 'Vietnamese Dong', symbol: '₫', decimalPlaces: 0),
    );
  }
}
