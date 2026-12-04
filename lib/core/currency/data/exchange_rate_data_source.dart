import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ExchangeRateDataSource {
  final FirebaseFirestore _firestore;
  final SharedPreferences _prefs;

  ExchangeRateDataSource({
    FirebaseFirestore? firestore,
    required SharedPreferences prefs,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _prefs = prefs;

  static const String _lastUpdatedKey = 'exchange_rate_last_updated';
  static const String _cacheKey = 'exchange_rates_json';

  static const Duration _maxAge = Duration(hours: 6);

  /// Order: Firestore cache (filled by the scheduled Cloud Function) → public rates API (works on the
  /// free Spark plan where Functions can't run) → last locally cached rates → static baseline.
  Future<Map<String, double>> getLatestRates() async {
    try {
      final snapshot = await _firestore.collection('exchange_rate_cache').get();
      if (snapshot.docs.isNotEmpty) {
        final rates = <String, double>{};
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final rate = (data['rate'] as num?)?.toDouble() ?? 1.0;
          rates[doc.id.toUpperCase()] = rate;
        }
        await _saveCache(rates);
        return rates;
      }
    } catch (_) {
      // Offline or Firestore unavailable – try the other sources below.
    }

    final lastUpdated = getLastUpdated();
    final cacheFresh = lastUpdated != null && DateTime.now().difference(lastUpdated) < _maxAge;
    if (!cacheFresh) {
      final fromApi = await _fetchFromPublicApi();
      if (fromApi != null) {
        await _saveCache(fromApi);
        return fromApi;
      }
    }

    final cachedJson = _prefs.getString(_cacheKey);
    if (cachedJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(cachedJson);
        return decoded.map((key, value) => MapEntry(key, (value as num).toDouble()));
      } catch (_) {}
    }

    // Default fallback baseline rates relative to USD base
    return {
      'USD': 1.0,
      'VND': 25000.0,
      'EUR': 0.92,
      'JPY': 155.0,
      'GBP': 0.79,
      'AUD': 1.50,
      'CAD': 1.36,
      'SGD': 1.35,
      'THB': 36.5,
    };
  }

  Future<Map<String, double>?> _fetchFromPublicApi() async {
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final rates = body['rates'] as Map<String, dynamic>?;
      if (rates == null || rates.isEmpty) return null;
      return rates.map((k, v) => MapEntry(k.toUpperCase(), (v as num).toDouble()));
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveCache(Map<String, double> rates) async {
    await _prefs.setString(_cacheKey, jsonEncode(rates));
    await _prefs.setInt(_lastUpdatedKey, DateTime.now().millisecondsSinceEpoch);
  }

  DateTime? getLastUpdated() {
    final millis = _prefs.getInt(_lastUpdatedKey);
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
}
