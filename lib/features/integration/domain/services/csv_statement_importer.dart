import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_source.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../automation/domain/services/auto_classifier_service.dart';

class CsvStatementImporter {
  final AutoClassifierService _classifier;

  CsvStatementImporter({AutoClassifierService? classifier})
      : _classifier = classifier ?? AutoClassifierService();

  /// Parses CSV content string with flexible column mapping.
  /// Expected CSV format example:
  /// Date,Description,Amount,Type,Payee
  /// 2023-10-01,Phở bò,50000,expense,Nhà hàng Phở 24
  List<TransactionEntity> parseCsv(
    String csvContent, {
    int dateColIndex = 0,
    int descColIndex = 1,
    int amountColIndex = 2,
    int typeColIndex = 3,
    int payeeColIndex = 4,
    bool hasHeader = true,
  }) {
    final lines = const LineSplitter().convert(csvContent);
    if (lines.isEmpty) return [];

    final startIndex = hasHeader ? 1 : 0;
    final transactions = <TransactionEntity>[];
    final seenHashes = <String>{};

    for (int i = startIndex; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      final cols = _parseCsvLine(line);
      if (cols.length <= amountColIndex) continue;

      try {
        final dateStr = cols[dateColIndex].trim();
        final date = DateTime.tryParse(dateStr) ?? DateTime.now();

        final desc = descColIndex < cols.length ? cols[descColIndex].trim() : 'Imported Transaction';
        final amountStr = cols[amountColIndex].trim().replaceAll(RegExp(r'[^0-9.-]'), '');
        final amountNum = double.tryParse(amountStr) ?? 0.0;
        // App-wide convention: amountMinor = major units x 100.
        final amountMinor = (amountNum.abs() * 100).round();

        // An explicit Type column wins; otherwise fall back to the sign of the amount.
        final typeStr = typeColIndex < cols.length ? cols[typeColIndex].trim().toLowerCase() : '';
        final bool isIncome;
        if (typeStr.contains('income') || typeStr == 'thu' || typeStr.contains('credit')) {
          isIncome = true;
        } else if (typeStr.contains('expense') || typeStr == 'chi' || typeStr.contains('debit')) {
          isIncome = false;
        } else {
          isIncome = amountNum > 0;
        }
        final type = isIncome ? TransactionType.income : TransactionType.expense;

        final payee = payeeColIndex < cols.length && cols[payeeColIndex].isNotEmpty
            ? cols[payeeColIndex].trim()
            : null;

        // Duplicate detection via content hash
        final rawKey = '${date.toIso8601String()}_${amountMinor}_${desc}_${payee ?? ""}';
        final bytes = utf8.encode(rawKey);
        final hash = sha256.convert(bytes).toString();

        if (seenHashes.contains(hash)) {
          continue; // Duplicate transaction in statement
        }
        seenHashes.add(hash);

        final category = _classifier.classify(desc, payee ?? '');

        transactions.add(TransactionEntity(
          id: 'csv_import_${date.millisecondsSinceEpoch}_$i',
          title: desc,
          amountMinor: amountMinor,
          currency: 'VND',
          categoryId: category,
          source: TransactionSource.import,
          type: type,
          date: date,
          payee: payee,
          note: 'Imported via CSV Statement',
        ));
      } catch (e) {
        // Skip malformed lines
        continue;
      }
    }

    return transactions;
  }

  List<String> _parseCsvLine(String line) {
    final result = <String>[];
    bool inQuotes = false;
    StringBuffer buffer = StringBuffer();

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        result.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }
    result.add(buffer.toString());
    return result;
  }
}
