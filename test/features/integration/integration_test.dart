import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/integration/domain/services/bank_notification_parser.dart';
import 'package:final_app/features/integration/domain/services/csv_statement_importer.dart';
import 'package:final_app/features/integration/data/services/mock_bank_connector.dart';
import 'package:final_app/features/integration/domain/entities/investment_entity.dart';
import 'package:final_app/features/integration/domain/entities/asset_type.dart';
import 'package:final_app/features/transaction/domain/entities/transaction_type.dart';

void main() {
  group('BankNotificationParser Tests', () {
    final parser = BankNotificationParser();

    test('Outgoing transfer with a dashed date is an expense', () {
      final tx = parser.parseNotification(
        'VCB: Tai khoan 0071001234567 bien dong -250,000VND luc 15-10-2023 10:20. Ref: Mua sam Aeon Mall',
        'Vietcombank',
      )!;
      expect(tx.type, TransactionType.expense);
      expect(tx.amountMinor, 25000000); // 250,000 VND x 100
      expect(tx.title, 'Mua sam Aeon Mall'); // merchant taken from "Ref:" (case-insensitive)
    });

    test('Incoming transfer with a dashed date is income', () {
      final tx = parser.parseNotification(
        'VCB: Tai khoan 0071001234567 bien dong +5,000,000VND luc 01-11-2023 08:00. Ref: Luong thang 10',
        'Vietcombank',
      )!;
      expect(tx.type, TransactionType.income);
      expect(tx.amountMinor, 500000000);
    });

    test('Message without an amount returns null', () {
      expect(parser.parseNotification('Ma OTP cua ban la 123456', 'VCB'), isNull);
    });
  });

  group('CsvStatementImporter Tests', () {
    test('Parses CSV statement correctly with auto-classification and duplicate detection', () {
      const csv = '''Date,Description,Amount,Type,Payee
2023-11-01,Phở bò,60000,expense,Phở 24
2023-11-01,Phở bò,60000,expense,Phở 24
2023-11-02,Lương tháng,20000000,income,Tech Company''';

      final importer = CsvStatementImporter();
      final txns = importer.parseCsv(csv);

      expect(txns.length, 2);
      expect(txns[0].title, 'Phở bò');
      expect(txns[0].amountMinor, 6000000); // 60,000 VND x 100
      expect(txns[0].type, TransactionType.expense);
      expect(txns[1].title, 'Lương tháng');
      expect(txns[1].amountMinor, 2000000000); // 20,000,000 VND x 100
      expect(txns[1].type, TransactionType.income);
    });
  });

  group('MockBankConnector Tests', () {
    test('Connects and fetches realistic transaction feed', () async {
      final connector = MockBankConnector(bankCode: 'vcb', bankName: 'Vietcombank');
      expect(connector.isConnected, false);

      final connected = await connector.connect('acc_1', 'token');
      expect(connected, true);
      expect(connector.isConnected, true);

      final txns = await connector.fetchTransactions('acc_1');
      expect(txns.isNotEmpty, true);
      expect(txns.first.source.name, 'import');

      await connector.disconnect('acc_1');
      expect(connector.isConnected, false);
    });
  });

  group('Investment P/L Calculation Tests', () {
    test('Calculates market value, cost basis, and profit/loss correctly', () {
      final investment = InvestmentEntity(
        id: 'inv_test',
        name: 'Bitcoin',
        symbol: 'BTC',
        type: AssetType.crypto,
        currentPrice: 2000000000.0,
        lastUpdated: DateTime.now(),
        lots: [
          InvestmentLotEntity(
            id: 'lot_1',
            buyDate: DateTime.now(),
            quantity: 1.0,
            costBasisPerUnit: 1600000000.0,
          ),
        ],
      );

      expect(investment.totalQuantity, 1.0);
      expect(investment.totalCostBasis, 1600000000.0);
      expect(investment.marketValue, 2000000000.0);
      expect(investment.profitLoss, 400000000.0);
      expect(investment.profitLossPercentage, 25.0);
    });
  });
}
