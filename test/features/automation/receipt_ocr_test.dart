import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/automation/domain/services/receipt_ocr_extractor.dart';

void main() {
  group('Receipt OCR Heuristic Extractor Tests (F29 & Accuracy Report)', () {
    final fixtures = [
      {'file': 'receipt_1.txt', 'expectedMerchant': 'WINMART SUPERMARKET', 'expectedAmount': 102000.0, 'expectedCategory': 'Groceries'},
      {'file': 'receipt_2.txt', 'expectedMerchant': 'HIGHLANDS COFFEE', 'expectedAmount': 110000.0, 'expectedCategory': 'Food & Dining'},
      {'file': 'receipt_3.txt', 'expectedMerchant': 'PHỞ 24 - LÊ LỢI', 'expectedAmount': 110000.0, 'expectedCategory': 'Food & Dining'},
      {'file': 'receipt_4.txt', 'expectedMerchant': 'NHÀ THUỐC LONG CHÂU', 'expectedAmount': 185000.0, 'expectedCategory': 'Health'},
      {'file': 'receipt_5.txt', 'expectedMerchant': 'CIRCLE K VIETNAM', 'expectedAmount': 26000.0, 'expectedCategory': 'Groceries'},
      {'file': 'receipt_6.txt', 'expectedMerchant': 'TỔNG CÔNG TY ĐIỆN LỰC TP.HCM', 'expectedAmount': 542500.0, 'expectedCategory': 'Utilities'},
      {'file': 'receipt_7.txt', 'expectedMerchant': 'CỬA HÀNG XĂNG DẦU PETROLIMEX', 'expectedAmount': 245000.0, 'expectedCategory': 'Transportation'},
      {'file': 'receipt_8.txt', 'expectedMerchant': 'TOUS LES JOURS BAKERY', 'expectedAmount': 358000.0, 'expectedCategory': 'Food & Dining'},
      {'file': 'receipt_9.txt', 'expectedMerchant': 'GRABRIDE RECEIPT', 'expectedAmount': 125000.0, 'expectedCategory': 'Transportation'},
      {'file': 'receipt_10.txt', 'expectedMerchant': 'CO.OPMART CỐNG QUỲNH', 'expectedAmount': 322000.0, 'expectedCategory': 'Groceries'},
    ];

    test('Run all 10 receipt OCR fixtures and generate extraction accuracy report table', () {
      print('\n=====================================================================================');
      print(' RECEIPT OCR EXTRACTION ACCURACY REPORT TABLE (F29)');
      print('=====================================================================================');
      print('${'Fixture'.padRight(15)} | ${'Extracted Merchant'.padRight(28)} | ${'Amount (VND)'.padRight(14)} | ${'Category'.padRight(16)} | ${'Confidence'.padRight(10)}');
      print('-' * 95);

      int successCount = 0;

      for (final fixture in fixtures) {
        final fileName = fixture['file'] as String;
        final file = File('test/fixtures/receipts/$fileName');
        expect(file.existsSync(), true, reason: 'Fixture file $fileName must exist');

        final rawText = file.readAsStringSync();
        final result = ReceiptOcrExtractor.extract(rawText);

        final expectedAmount = fixture['expectedAmount'] as double;
        final amountMatch = (result.totalAmount - expectedAmount).abs() < 1.0;
        if (amountMatch) {
          successCount++;
        }

        print('${fileName.padRight(15)} | ${result.merchantName.padRight(28)} | ${result.totalAmount.toStringAsFixed(0).padRight(14)} | ${(result.suggestedCategory ?? 'Unknown').padRight(16)} | ${(result.confidenceScore * 100).toStringAsFixed(0)}%');

        expect(result.totalAmount, expectedAmount);
      }

      print('=====================================================================================');
      print(' Accuracy Summary: $successCount / ${fixtures.length} (${(successCount / fixtures.length) * 100}%) successfully parsed.');
      print('=====================================================================================\n');

      expect(successCount, fixtures.length);
    });
  });
}
