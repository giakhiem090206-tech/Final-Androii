import '../entities/transaction_entity.dart';
import '../entities/category_entity.dart';

class SuggestCategoryUseCase {
  // Keyword dictionary mapping keywords to category name keys
  static final Map<String, String> keywordDictionary = {
    // Transport
    'grab': 'transport',
    'be': 'transport',
    'gojek': 'transport',
    'taxi': 'transport',
    'xe ôm': 'transport',
    'xăng': 'transport',
    'gas': 'transport',
    'parking': 'transport',
    'gửi xe': 'transport',
    'vé xe': 'transport',

    // Food & Dining
    'highlands': 'food',
    'starbucks': 'food',
    'phúc long': 'food',
    'coffee': 'food',
    'cà phê': 'food',
    'tea': 'food',
    'trà sữa': 'food',
    'phở': 'food',
    'bún': 'food',
    'cơm': 'food',
    'ăn': 'food',
    'nhà hàng': 'food',
    'restaurant': 'food',
    'lunch': 'food',
    'dinner': 'food',
    'breakfast': 'food',

    // Shopping & Supermarket
    'siêu thị': 'shopping',
    'supermarket': 'shopping',
    'vinmart': 'shopping',
    'winmart': 'shopping',
    'bach hoa xanh': 'shopping',
    'co.opmart': 'shopping',
    'shopee': 'shopping',
    'lazada': 'shopping',
    'tiki': 'shopping',
    'mua sắm': 'shopping',

    // Bills & Utilities
    'điện': 'bills',
    'nước': 'bills',
    'internet': 'bills',
    'wifi': 'bills',
    'tiền điện': 'bills',
    'tiền nước': 'bills',
    'bill': 'bills',
    'hóa đơn': 'bills',

    // Salary & Income
    'lương': 'salary',
    'salary': 'salary',
    'payroll': 'salary',
    'thưởng': 'bonus',
    'bonus': 'bonus',

    // Health
    'bệnh viện': 'health',
    'hospital': 'health',
    'thuốc': 'health',
    'pharmacy': 'health',

    // Education
    'học phí': 'education',
    'tuition': 'education',
    'school': 'education',
  };

  /// Suggests a category ID based on query (note/title), transaction history frequency, and available categories.
  String? execute({
    required String query,
    required List<TransactionEntity> recentTransactions,
    required List<CategoryEntity> categories,
  }) {
    if (categories.isEmpty) return null;

    final lowerQuery = query.toLowerCase().trim();

    // 1. Keyword matching from dictionary
    if (lowerQuery.isNotEmpty) {
      for (final entry in keywordDictionary.entries) {
        if (lowerQuery.contains(entry.key)) {
          final targetKey = entry.value;
          // Find category whose name or id matches targetKey
          final matchedCategory = categories.firstWhere(
            (c) => c.name.toLowerCase().contains(targetKey) || c.id.toLowerCase().contains(targetKey),
            orElse: () => categories.first,
          );
          if (matchedCategory.id.isNotEmpty) {
            return matchedCategory.id;
          }
        }
      }

      // 2. History matching: check if any recent transaction with similar note/title used a category
      for (final tx in recentTransactions) {
        final txNote = (tx.note ?? '').toLowerCase();
        final txTitle = tx.title.toLowerCase();
        if (txNote.contains(lowerQuery) || lowerQuery.contains(txNote) || txTitle.contains(lowerQuery)) {
          // Verify category still exists and is not archived
          if (categories.any((c) => c.id == tx.categoryId && !c.isArchived)) {
            return tx.categoryId;
          }
        }
      }
    }

    // 3. Frequency learning: most frequently used category in recent transactions
    if (recentTransactions.isNotEmpty) {
      final frequencyMap = <String, int>{};
      for (final tx in recentTransactions) {
        frequencyMap[tx.categoryId] = (frequencyMap[tx.categoryId] ?? 0) + 1;
      }
      if (frequencyMap.isNotEmpty) {
        final sortedCategories = frequencyMap.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        for (final entry in sortedCategories) {
          if (categories.any((c) => c.id == entry.key && !c.isArchived)) {
            return entry.key;
          }
        }
      }
    }

    // 4. Default fallback to first active category
    final activeCategories = categories.where((c) => !c.isArchived).toList();
    return activeCategories.isNotEmpty ? activeCategories.first.id : categories.first.id;
  }
}
