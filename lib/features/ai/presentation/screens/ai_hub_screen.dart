import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import '../../../recurring/presentation/providers/recurring_providers.dart';
import '../../domain/services/spending_prediction_service.dart';
import '../../domain/services/anomaly_detection_service.dart';
import '../../domain/services/personalized_saving_tips_service.dart';
import '../../domain/services/ai_chat_service.dart';
import 'ai_chat_screen.dart';

class AiHubScreen extends ConsumerStatefulWidget {
  const AiHubScreen({super.key});

  @override
  ConsumerState<AiHubScreen> createState() => _AiHubScreenState();
}

class _AiHubScreenState extends ConsumerState<AiHubScreen> {
  final SpendingPredictionService _predictionService = SpendingPredictionService();
  final AnomalyDetectionService _anomalyService = AnomalyDetectionService();
  final PersonalizedSavingTipsService _tipsService = PersonalizedSavingTipsService();

  List<dynamic> _predictions = [];
  List<dynamic> _anomalies = [];
  List<SavingTipEntity> _tips = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAiData();
  }

  Future<void> _loadAiData() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 500));
    final transactions = ref.read(transactionsStreamProvider).valueOrNull ?? [];
    final categories = ref.read(categoriesStreamProvider).valueOrNull ?? [];
    final recurringRules = ref.read(recurringRulesStreamProvider).valueOrNull ?? [];

    _predictions = _predictionService.predictNextMonthSpending(
      transactions: transactions,
      categories: categories,
      recurringRules: recurringRules,
    );

    _anomalies = _anomalyService.detectAnomalies(
      transactions: transactions,
      categories: categories,
    );

    _tips = await _tipsService.getPersonalizedTips(transactions: transactions, categories: categories);

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Financial Intelligence Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            tooltip: 'AI Chat Advisor',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AiChatScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAiData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    elevation: 0,
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ExpansionTile(
                      leading: Icon(Icons.privacy_tip_outlined, color: Theme.of(context).colorScheme.primary),
                      title: const Text('Privacy & AI transparency', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Analysis runs on your device', style: TextStyle(fontSize: 12)),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      children: [
                        Text(
                          AiChatService.privacyAndAiStatement,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('📊 Next Month Spending Forecast', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_predictions.isEmpty)
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.hourglass_empty),
                        title: Text('Not enough history yet'),
                        subtitle: Text('Forecasts use a weighted average of the last 3 months of spending per category. '
                            'They appear once there is at least one full previous month of expenses.'),
                      ),
                    ),
                  ..._predictions.map((p) => Card(
                        child: ListTile(
                          title: Text(p.categoryName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            'Predicted: ${_m(p.predictedAmount, p.currency)}\n'
                            'Range: ${_m(p.confidenceLower, p.currency)} – ${_m(p.confidenceUpper, p.currency)}',
                          ),
                          isThreeLine: true,
                          trailing: Icon(
                            p.trendSlope >= 0 ? Icons.trending_up : Icons.trending_down,
                            color: p.trendSlope >= 0 ? Colors.red : Colors.green,
                          ),
                        ),
                      )),
                  const SizedBox(height: 24),
                  const Text('⚠️ Anomaly & Spike Alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _anomalies.isEmpty
                      ? const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No anomalies or spending spikes detected.')))
                      : Column(
                          children: _anomalies.map((a) => Card(
                                color: Colors.orange.withOpacity(0.05),
                                child: ListTile(
                                  leading: const Icon(Icons.warning, color: Colors.orange),
                                  title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text(a.explanation),
                                  trailing: Text(_m(a.amount, a.currency), style: const TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              )).toList(),
                        ),
                  const SizedBox(height: 24),
                  const Text('💡 Personalized Saving Tips', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._tips.map((t) => Card(
                        child: ListTile(
                          leading: const Icon(Icons.lightbulb, color: Colors.green),
                          title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(t.detail),
                              if (t.estimatedSaving > 0) ...[
                                const SizedBox(height: 6),
                                Text('Potential saving: ~${_m(t.estimatedSaving, t.currency)}/month',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                              ],
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
    );
  }

  static String _m(num v, String currency) => CurrencyFormatter.format(v.round(), currencyCode: currency);
}
