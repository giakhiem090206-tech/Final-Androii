import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/services/mock_bank_connector.dart';
import '../../domain/services/csv_statement_importer.dart';
import '../../domain/services/bank_notification_parser.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';

class BankIntegrationScreen extends ConsumerStatefulWidget {
  const BankIntegrationScreen({super.key});

  @override
  ConsumerState<BankIntegrationScreen> createState() => _BankIntegrationScreenState();
}

class _BankIntegrationScreenState extends ConsumerState<BankIntegrationScreen> {
  final List<MockBankConnector> _connectors = [
    MockBankConnector(bankCode: 'vcb', bankName: 'Vietcombank (VCB)', isConnected: true),
    MockBankConnector(bankCode: 'momo', bankName: 'Momo E-Wallet', isConnected: true),
    MockBankConnector(bankCode: 'zalopay', bankName: 'ZaloPay', isConnected: false),
    MockBankConnector(bankCode: 'paypal', bankName: 'PayPal', isConnected: false),
  ];

  bool _isSyncing = false;
  String _statusMessage = '';

  Future<void> _saveAll(List<TransactionEntity> txns) async {
    final repo = ref.read(transactionRepositoryProvider);
    final uid = ref.read(currentUserProvider)?.uid;
    for (final txn in txns) {
      await repo.addTransaction(txn, userId: uid);
    }
  }

  Future<void> _syncBank(MockBankConnector connector) async {
    setState(() {
      _isSyncing = true;
      _statusMessage = 'Syncing transactions from ${connector.bankName}...';
    });

    try {
      final txns = await connector.fetchTransactions('acc_main');
      await _saveAll(txns);
      setState(() {
        _statusMessage = 'Successfully synced ${txns.length} transactions from ${connector.bankName}!';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Error syncing: $e';
      });
    } finally {
      setState(() {
        _isSyncing = false;
      });
    }
  }

  Future<void> _importSampleCsv() async {
    const sampleCsv = '''Date,Description,Amount,Type,Payee
2023-10-01,Phở bò đặc biệt,65000,expense,Phở 24
2023-10-02,Lương tháng 10,22000000,income,Tech Corp
2023-10-03,Cà phê sữa đá,35000,expense,Highlands Coffee''';

    final importer = CsvStatementImporter();
    final txns = importer.parseCsv(sampleCsv);
    await _saveAll(txns);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Successfully imported ${txns.length} transactions from CSV statement!')),
    );
  }

  Future<void> _testNotificationParser() async {
    final parser = BankNotificationParser();
    const sms = 'VCB: Tai khoan 0071001234567 bien dong -250,000VND luc 15-10-2023 10:20. Ref: Mua sam Aeon Mall';
    final txn = parser.parseNotification(sms, 'Vietcombank');
    if (txn != null) {
      await _saveAll([txn]);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Parsed notification: ${txn.title} (${txn.type.name}, ${CurrencyFormatter.format(txn.amountMinor ~/ 100)})')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank & E-Wallet Link'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Open Banking Report',
            onPressed: () => context.push('/open-banking-report'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text('Connected Accounts', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ..._connectors.map((connector) {
            final badge = _providerStyle(connector.bankCode);
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: badge.$2.withValues(alpha: connector.isConnected ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: badge.$2.withValues(alpha: connector.isConnected ? 0.4 : 0.15),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(badge.$1, color: connector.isConnected ? badge.$2 : Colors.grey, size: 20),
                      Text(
                        badge.$3,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: connector.isConnected ? badge.$2 : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                title: Text(connector.bankName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(connector.isConnected ? 'Connected via Secure OAuth' : 'Disconnected'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (connector.isConnected)
                      IconButton(
                        icon: const Icon(Icons.sync),
                        tooltip: 'Sync Transactions',
                        onPressed: _isSyncing ? null : () => _syncBank(connector),
                      ),
                    Switch(
                      value: connector.isConnected,
                      onChanged: (val) async {
                        if (val) {
                          await connector.connect('acc_main', 'mock_token');
                        } else {
                          await connector.disconnect('acc_main');
                        }
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
          if (_statusMessage.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_statusMessage, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 24),
          Text('Statement & Notification Importers', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_file, color: Colors.blue),
                  title: const Text('Import CSV / Excel Bank Statement'),
                  subtitle: const Text('Parse statements with column mapping & duplicate detection'),
                  trailing: ElevatedButton(
                    onPressed: _importSampleCsv,
                    child: const Text('Import CSV'),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active, color: Colors.orange),
                  title: const Text('Test Bank SMS Notification Parser'),
                  subtitle: const Text('Simulate incoming bank SMS push notification parsing'),
                  trailing: OutlinedButton(
                    onPressed: _testNotificationParser,
                    child: const Text('Test SMS'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.4),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.verified_user_outlined, size: 20),
                      SizedBox(width: 8),
                      Text('Regulatory & Security Notice', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('All bank connectors use mock sandbox credentials adhering to State Bank of Vietnam open-banking security standards. No banking passwords are stored locally.'),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => context.push('/open-banking-report'),
                    child: const Text('Read Full Open-Banking Report →'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color, String) _providerStyle(String code) {
    switch (code.toLowerCase()) {
      case 'vcb':
        return (Icons.account_balance_rounded, const Color(0xFF007A33), 'VCB');
      case 'momo':
        return (Icons.account_balance_wallet_rounded, const Color(0xFFD82D8B), 'MoMo');
      case 'zalopay':
        return (Icons.qr_code_2_rounded, const Color(0xFF0068FF), 'Zalo');
      case 'paypal':
        return (Icons.payment_rounded, const Color(0xFF003087), 'PayPal');
      default:
        return (Icons.account_balance_rounded, Colors.blueGrey, code.toUpperCase());
    }
  }
}
