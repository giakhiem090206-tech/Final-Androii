import 'package:intl/intl.dart';
import '../entities/receipt_ocr_result.dart';
import 'auto_classifier_service.dart';

class ReceiptOcrExtractor {
  static final List<String> _totalKeywords = [
    'tổng cộng',
    'tong cong',
    'thành tiền',
    'thanh tien',
    'tổng thanh toán',
    'tong thanh toan',
    'tổng tiền',
    'tong tien',
    'total',
    'amount due',
  ];

  static ReceiptOcrResult extract(String rawText, {String? imageUrl}) {
    final lines = rawText.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    String merchantName = _extractMerchantName(lines);
    double totalAmount = _extractTotalAmount(lines, rawText);
    DateTime? date = _extractDate(rawText);
    double confidenceScore = _calculateConfidence(merchantName, totalAmount, date);

    final classifier = AutoClassifierService();
    String? suggestedCategory = classifier.classify(merchantName, rawText);

    return ReceiptOcrResult(
      merchantName: merchantName,
      totalAmount: totalAmount,
      date: date ?? DateTime.now(),
      rawText: rawText,
      suggestedCategory: suggestedCategory,
      confidenceScore: confidenceScore,
      receiptImageUrl: imageUrl,
    );
  }

  static String _extractMerchantName(List<String> lines) {
    if (lines.isEmpty) return 'Unknown Store';

    // Look for first line that is not a date, address, or phone number
    for (int i = 0; i < lines.length && i < 3; i++) {
      final line = lines[i];
      if (line.length < 3) continue;
      if (line.toLowerCase().contains('hóa đơn') || line.toLowerCase().contains('bill') || line.toLowerCase().contains('phiếu')) {
        continue;
      }
      if (_isDateString(line) || _isPhoneString(line)) continue;
      return line;
    }
    return lines.first;
  }

  static double _extractTotalAmount(List<String> lines, String rawText) {
    // Search line by line for total keywords
    for (final line in lines) {
      final lower = line.toLowerCase();
      for (final kw in _totalKeywords) {
        if (lower.contains(kw)) {
          final amt = _parseAmountFromLine(line);
          if (amt > 0) return amt;
        }
      }
    }

    // Fallback: search all numbers with VNĐ / ₫ / đ or find largest realistic amount
    final regex = RegExp(r'([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]+)\s*(?:vnđ|vnd|đ|₫)?', caseSensitive: false);
    double maxAmt = 0.0;
    for (final line in lines) {
      final matches = regex.allMatches(line);
      for (final m in matches) {
        final val = _parseCleanNumber(m.group(1) ?? '');
        if (val > maxAmt && val < 100000000) { // realistic transaction limit 100M VND
          maxAmt = val;
        }
      }
    }
    return maxAmt;
  }

  static double _parseAmountFromLine(String line) {
    // Extract digits and separators from line
    final clean = line.replaceAll(RegExp(r'[^0-9.,]'), ' ');
    final parts = clean.trim().split(RegExp(r'\s+'));
    for (final p in parts.reversed) {
      final val = _parseCleanNumber(p);
      if (val > 0) return val;
    }
    return 0.0;
  }

  static double _parseCleanNumber(String str) {
    if (str.isEmpty) return 0.0;
    // Remove dots and commas used as thousand separators in VN receipts (e.g. 150.000 or 150,000)
    final normalized = str.replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(normalized) ?? 0.0;
  }

  static DateTime? _extractDate(String rawText) {
    // Regex for dd/MM/yyyy, dd-MM-yyyy, dd.MM.yyyy
    final regex = RegExp(r'\b(0[1-9]|[12][0-9]|3[01])[-/.](0[1-9]|1[012])[-/.](20\d\d|\d\d)\b');
    final match = regex.firstMatch(rawText);
    if (match != null) {
      final dateStr = match.group(0)!;
      try {
        for (final fmt in ['dd/MM/yyyy', 'dd-MM-yyyy', 'dd.MM.yyyy', 'dd/MM/yy']) {
          return DateFormat(fmt).parse(dateStr);
        }
      } catch (_) {}
    }
    return null;
  }

  static bool _isDateString(String str) {
    return RegExp(r'\b\d{1,2}[-/.]\d{1,2}[-/.]\d{2,4}\b').hasMatch(str);
  }

  static bool _isPhoneString(String str) {
    return RegExp(r'(?:tel|phone|dt|đt|sđt)[:\s]*[0-9\s-]+', caseSensitive: false).hasMatch(str);
  }

  static double _calculateConfidence(String merchant, double amount, DateTime? date) {
    double score = 0.5;
    if (merchant != 'Unknown Store' && merchant.isNotEmpty) score += 0.2;
    if (amount > 0) score += 0.2;
    if (date != null) score += 0.1;
    return score > 1.0 ? 1.0 : score;
  }
}
