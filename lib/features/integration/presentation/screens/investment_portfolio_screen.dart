import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../domain/entities/investment_entity.dart';
import '../../domain/entities/asset_type.dart';
import '../providers/investment_providers.dart';
import '../../../../core/utils/currency_formatter.dart';

class InvestmentPortfolioScreen extends ConsumerStatefulWidget {
  const InvestmentPortfolioScreen({super.key});

  @override
  ConsumerState<InvestmentPortfolioScreen> createState() => _InvestmentPortfolioScreenState();
}

class _InvestmentPortfolioScreenState extends ConsumerState<InvestmentPortfolioScreen> {
  @override
  Widget build(BuildContext context) {
    final investmentsAsync = ref.watch(investmentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Investments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Market Prices',
            onPressed: () {
              ref.read(investmentsProvider.notifier).refreshPrices();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Market prices refreshed from CoinGecko & valuation feeds.')),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/investments/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add Investment'),
      ),
      body: investmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, st) => Center(child: Text('Error: $err')),
        data: (investments) {
          final totalMarketValue = investments.fold(0.0, (sum, i) => sum + i.marketValue);
          final totalCostBasis = investments.fold(0.0, (sum, i) => sum + i.totalCostBasis);
          final totalProfitLoss = totalMarketValue - totalCostBasis;
          final totalProfitLossPercent = totalCostBasis > 0 ? (totalProfitLoss / totalCostBasis) * 100 : 0.0;

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  border: Border.all(color: Colors.amber.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline, color: Colors.amber.shade800),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tracking Only: No trading or money movement takes place inside the app.',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.amber.shade900),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Investment Portfolio', style: TextStyle(fontSize: 14, color: Colors.grey)),
                      const SizedBox(height: 8),
                      Text(
                        CurrencyFormatter.format(totalMarketValue.toInt(), currencyCode: 'VND'),
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Cost Basis', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text(CurrencyFormatter.format(totalCostBasis.toInt(), currencyCode: 'VND'), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Total Profit / Loss', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text(
                                '${totalProfitLoss >= 0 ? "+" : ""}${CurrencyFormatter.format(totalProfitLoss.toInt(), currencyCode: 'VND')} (${totalProfitLossPercent.toStringAsFixed(2)}%)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: totalProfitLoss >= 0 ? Colors.green : Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (investments.isNotEmpty) ...[
                Text('Asset Allocation', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: _buildPieSections(investments, totalMarketValue),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              Text('Holdings', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              if (investments.isEmpty)
                const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('No investments recorded yet.')))
              else
                ...investments.map((inv) {
                  final style = _assetStyle(inv.type);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: style.$2.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: style.$2.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(style.$1, color: style.$2, size: 19),
                            Text(
                              inv.symbol.substring(0, inv.symbol.length > 4 ? 4 : inv.symbol.length),
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: style.$2),
                            ),
                          ],
                        ),
                      ),
                      title: Text(inv.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${inv.type.displayName} • Qty: ${inv.totalQuantity}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(inv.marketValue.toInt(), currencyCode: 'VND'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${inv.profitLoss >= 0 ? "+" : ""}${inv.profitLossPercentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: inv.profitLoss >= 0 ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                      onTap: () {},
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  (IconData, Color) _assetStyle(AssetType type) {
    switch (type) {
      case AssetType.stock:
        return (Icons.candlestick_chart_rounded, Colors.blue);
      case AssetType.crypto:
        return (Icons.currency_bitcoin_rounded, Colors.orange);
      case AssetType.gold:
        return (Icons.workspace_premium_rounded, Colors.amber.shade700);
      case AssetType.realEstate:
        return (Icons.home_work_rounded, Colors.teal);
      case AssetType.savingsDeposit:
        return (Icons.savings_rounded, Colors.purple);
    }
  }

  List<PieChartSectionData> _buildPieSections(List<InvestmentEntity> investments, double total) {
    if (total == 0) return [];

    final Map<AssetType, double> typeMap = {};
    for (final inv in investments) {
      typeMap[inv.type] = (typeMap[inv.type] ?? 0.0) + inv.marketValue;
    }

    final colors = [Colors.blue, Colors.orange, Colors.purple, Colors.green, Colors.teal];
    int colorIndex = 0;

    return typeMap.entries.map((entry) {
      final percentage = (entry.value / total) * 100;
      final color = colors[colorIndex % colors.length];
      colorIndex++;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 50,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }
}
