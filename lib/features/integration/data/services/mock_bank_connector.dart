import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_source.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../automation/domain/services/auto_classifier_service.dart';
import '../../domain/services/bank_connector.dart';

class MockBankConnector implements BankConnector {
  final String _bankCode;
  final String _bankName;
  bool _connected;
  final AutoClassifierService _classifier;

  MockBankConnector({
    required String bankCode,
    required String bankName,
    bool isConnected = false,
    AutoClassifierService? classifier,
  })  : _bankCode = bankCode,
        _bankName = bankName,
        _connected = isConnected,
        _classifier = classifier ?? AutoClassifierService();

  @override
  String get bankCode => _bankCode;

  @override
  String get bankName => _bankName;

  @override
  bool get isConnected => _connected;

  @override
  Future<bool> connect(String accountId, String credentials) async {
    // Simulate secure OAuth / token exchange handshake
    await Future.delayed(const Duration(milliseconds: 600));
    if (credentials.isNotEmpty) {
      _connected = true;
      return true;
    }
    return false;
  }

  @override
  Future<void> disconnect(String accountId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _connected = false;
  }

  @override
  Future<List<TransactionEntity>> fetchTransactions(
    String accountId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (!_connected) {
      throw Exception('Bank account $_bankName ($accountId) is not connected.');
    }

    final now = DateTime.now();
    final rawList = _getMockRawTransactions(_bankCode, now);

    final transactions = <TransactionEntity>[];
    for (int i = 0; i < rawList.length; i++) {
      final raw = rawList[i];
      final title = raw['title'] as String;
      final amount = raw['amount'] as int;
      final type = raw['type'] as TransactionType;
      final date = raw['date'] as DateTime;
      final payee = raw['payee'] as String?;

      if (startDate != null && date.isBefore(startDate)) continue;
      if (endDate != null && date.isAfter(endDate)) continue;

      final category = _classifier.classify(title, payee ?? '');

      transactions.add(TransactionEntity(
        id: '${_bankCode}_txn_${now.millisecondsSinceEpoch}_$i',
        title: title,
        amountMinor: amount * 100, // app-wide convention: major units x 100
        currency: 'VND',
        categoryId: category,
        source: TransactionSource.import,
        type: type,
        date: date,
        payee: payee,
        note: 'Synced from $_bankName ($accountId)',
      ));
    }

    return transactions;
  }

  List<Map<String, dynamic>> _getMockRawTransactions(String code, DateTime now) {
    switch (code) {
      case 'vcb':
        return [
          {
            'title': 'Luong thang',
            'amount': 25000000,
            'type': TransactionType.income,
            'date': now.subtract(const Duration(days: 1)),
            'payee': 'Công ty CP Tech Solutions',
          },
          {
            'title': 'Highlands Coffee',
            'amount': 55000,
            'type': TransactionType.expense,
            'date': now.subtract(const Duration(hours: 12)),
            'payee': 'Highlands Coffee',
          },
          {
            'title': 'Thanh toan tien dien',
            'amount': 850000,
            'type': TransactionType.expense,
            'date': now.subtract(const Duration(days: 3)),
            'payee': 'EVN HCMC',
          },
        ];
      case 'momo':
        return [
          {
            'title': 'GrabBike ride',
            'amount': 45000,
            'type': TransactionType.expense,
            'date': now.subtract(const Duration(hours: 4)),
            'payee': 'Grab',
          },
          {
            'title': 'Mua Sam Winmart',
            'amount': 320000,
            'type': TransactionType.expense,
            'date': now.subtract(const Duration(days: 2)),
            'payee': 'WinMart',
          },
        ];
      case 'zalopay':
        return [
          {
            'title': 'Tiki Shopping',
            'amount': 450000,
            'type': TransactionType.expense,
            'date': now.subtract(const Duration(days: 4)),
            'payee': 'Tiki',
          },
        ];
      case 'paypal':
        return [
          {
            'title': 'Freelance Client Payout',
            'amount': 5000000,
            'type': TransactionType.income,
            'date': now.subtract(const Duration(days: 5)),
            'payee': 'Global Client LLC',
          },
        ];
      default:
        return [
          {
            'title': 'General Store',
            'amount': 100000,
            'type': TransactionType.expense,
            'date': now.subtract(const Duration(days: 1)),
            'payee': 'Local Shop',
          },
        ];
    }
  }
}
