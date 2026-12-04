import 'package:shared_preferences/shared_preferences.dart';

class AutoClassifierService {
  // Keyword dictionary mapping keywords to category IDs/names
  static final Map<String, String> _keywordDictionary = {
    // Food & Dining
    'phở': 'Food & Dining',
    'cơm': 'Food & Dining',
    'bún': 'Food & Dining',
    'bánh mì': 'Food & Dining',
    'coffee': 'Food & Dining',
    'cà phê': 'Food & Dining',
    'trà sữa': 'Food & Dining',
    'tea': 'Food & Dining',
    'nhà hàng': 'Food & Dining',
    'restaurant': 'Food & Dining',
    'lẩu': 'Food & Dining',
    'nướng': 'Food & Dining',
    'pizza': 'Food & Dining',
    'burger': 'Food & Dining',
    'kfc': 'Food & Dining',
    'highlands': 'Food & Dining',
    'starbucks': 'Food & Dining',

    // Groceries & Supermarket
    'winmart': 'Groceries',
    'co.op': 'Groceries',
    'bach hoa xanh': 'Groceries',
    'bách hóa xanh': 'Groceries',
    'supermarket': 'Groceries',
    'siêu thị': 'Groceries',
    'market': 'Groceries',
    'mart': 'Groceries',
    'circle k': 'Groceries',
    'gs25': 'Groceries',
    '7-eleven': 'Groceries',
    'thực phẩm': 'Groceries',

    // Transportation
    'grab': 'Transportation',
    'be': 'Transportation',
    'gojek': 'Transportation',
    'taxi': 'Transportation',
    'xăng': 'Transportation',
    'gasoline': 'Transportation',
    'parking': 'Transportation',
    'gửi xe': 'Transportation',
    'vé xe': 'Transportation',

    // Utilities & Bills
    'điện': 'Utilities',
    'electric': 'Utilities',
    'nước': 'Utilities',
    'water': 'Utilities',
    'internet': 'Utilities',
    'wifi': 'Utilities',
    'fpt': 'Utilities',
    'viettel': 'Utilities',
    'mobifone': 'Utilities',
    'vinaphone': 'Utilities',

    // Health & Medical
    'thuốc': 'Health',
    'pharmacy': 'Health',
    'nhà thuốc': 'Health',
    'long châu': 'Health',
    'pharmacity': 'Health',
    'bệnh viện': 'Health',
    'clinic': 'Health',
    'hospital': 'Health',
  };

  // Static storage for user corrections (in-memory cache + SharedPreferences sync)
  static final Map<String, String> _userCorrections = {};

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith('auto_class_correction_')) {
        final merchant = key.replaceFirst('auto_class_correction_', '');
        final category = prefs.getString(key);
        if (category != null) {
          _userCorrections[merchant.toLowerCase()] = category;
        }
      }
    }
  }

  /// Logs a user correction for future classification improvement
  Future<void> logUserCorrection(String merchantOrTitle, String correctedCategory) async {
    final key = merchantOrTitle.trim().toLowerCase();
    _userCorrections[key] = correctedCategory;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auto_class_correction_$key', correctedCategory);
  }

  /// Combines user corrections, keyword dictionary, and fallback rules
  String classify(String merchantName, String rawText) {
    final query = '$merchantName $rawText'.toLowerCase();

    // 1. Check user history / corrections first (highest priority)
    for (final entry in _userCorrections.entries) {
      if (query.contains(entry.key)) {
        return entry.value;
      }
    }

    // 2. Check keyword dictionary
    for (final entry in _keywordDictionary.entries) {
      if (query.contains(entry.key)) {
        return entry.value;
      }
    }

    // 3. Fallback heuristic based on merchant name or general category
    if (merchantName.toLowerCase().contains('store') || merchantName.toLowerCase().contains('shop')) {
      return 'Shopping';
    }

    return 'General Expenses';
  }
}
