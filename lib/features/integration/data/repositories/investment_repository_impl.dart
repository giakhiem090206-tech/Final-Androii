import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/asset_type.dart';
import '../../domain/entities/investment_entity.dart';
import '../../domain/repositories/investment_repository.dart';

class InvestmentRepositoryImpl implements InvestmentRepository {
  // Stored per signed-in user so accounts on the same device don't see each other's portfolio.
  String get _storageKey => 'saved_investments_v2_${FirebaseAuth.instance.currentUser?.uid ?? 'local'}';

  final List<InvestmentEntity> _cache = [];
  bool _initialized = false;

  InvestmentRepositoryImpl() {
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_storageKey);
    if (jsonStr != null) {
      try {
        final list = (jsonDecode(jsonStr) as List<dynamic>)
            .map((e) => InvestmentEntity.fromJson(e as Map<String, dynamic>))
            .toList();
        _cache.clear();
        _cache.addAll(list);
      } catch (_) {}
    }
    // New users start with an empty portfolio (a hard-coded demo portfolio used to appear in every
    // account and inflated the Home net worth by ~427M VND).
    _initialized = true;
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = _cache.map((e) => e.toJson()).toList();
    await prefs.setString(_storageKey, jsonEncode(jsonList));
  }

  @override
  Future<List<InvestmentEntity>> getInvestments() async {
    await _loadInitialData();
    return List.unmodifiable(_cache);
  }

  @override
  Stream<List<InvestmentEntity>> watchInvestments() async* {
    await _loadInitialData();
    yield List.unmodifiable(_cache);
    yield List.unmodifiable(_cache);
  }

  @override
  Future<void> addInvestment(InvestmentEntity investment) async {
    await _loadInitialData();
    _cache.add(investment);
    await _saveToPrefs();
  }

  @override
  Future<void> updateInvestment(InvestmentEntity investment) async {
    await _loadInitialData();
    final index = _cache.indexWhere((e) => e.id == investment.id);
    if (index != -1) {
      _cache[index] = investment;
      await _saveToPrefs();
    }
  }

  @override
  Future<void> deleteInvestment(String id) async {
    await _loadInitialData();
    _cache.removeWhere((e) => e.id == id);
    await _saveToPrefs();
  }

  @override
  Future<void> refreshPrices() async {
    await _loadInitialData();
    try {
      final response = await http.get(
        Uri.parse('https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum,tether,solana&vs_currencies=vnd'),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        for (int i = 0; i < _cache.length; i++) {
          final inv = _cache[i];
          if (inv.type == AssetType.crypto) {
            String? coinId;
            if (inv.symbol.toUpperCase() == 'BTC') coinId = 'bitcoin';
            if (inv.symbol.toUpperCase() == 'ETH') coinId = 'ethereum';
            if (inv.symbol.toUpperCase() == 'SOL') coinId = 'solana';

            if (coinId != null && data[coinId] != null) {
              final priceVnd = (data[coinId]['vnd'] as num).toDouble();
              _cache[i] = inv.copyWith(currentPrice: priceVnd, lastUpdated: DateTime.now());
            }
          }
        }
        await _saveToPrefs();
      }
    } catch (_) {
      // Fallback if offline
    }
  }
}
