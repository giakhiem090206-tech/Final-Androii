import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../transaction/domain/entities/category_entity.dart';
import '../entities/anomaly_alert_entity.dart';

class AnomalyDetectionService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    await _notificationsPlugin.initialize(initSettings);
    _isInitialized = true;
  }

  List<AnomalyAlertEntity> detectAnomalies({
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
  }) {
    final List<AnomalyAlertEntity> alerts = [];
    final categoryMap = {for (var c in categories) c.id: c.name};

    final expenses = transactions.where((t) => t.type == TransactionType.expense && !t.isHidden).toList();
    if (expenses.isEmpty) return alerts;

    final Map<String, List<TransactionEntity>> categoryTxs = {};
    for (final tx in expenses) {
      categoryTxs.putIfAbsent(tx.categoryId, () => []).add(tx);
    }

    for (final entry in categoryTxs.entries) {
      final catId = entry.key;
      final catName = categoryMap[catId] ?? 'Category';
      final txList = entry.value;
      if (txList.length < 3) continue;

      final amounts = txList.map((t) => t.amountMinor / 100.0).toList();
      amounts.sort();
      final median = _calculateMedian(amounts);

      final absDevs = amounts.map((a) => (a - median).abs()).toList();
      absDevs.sort();
      final mad = _calculateMedian(absDevs);

      final effectiveMad = mad == 0 ? (amounts.last - amounts.first) / 4.0 : mad;
      final threshold = median + (3.0 * effectiveMad);

      for (final tx in txList) {
        final amountMajor = tx.amountMinor / 100.0;
        if (amountMajor > threshold && effectiveMad > 0) {
          final ratio = median > 0 ? (amountMajor / median) : (amountMajor / (threshold > 0 ? threshold : 1.0));
          final roundedRatio = double.parse(ratio.toStringAsFixed(1));
          alerts.add(AnomalyAlertEntity(
            id: 'robust_${tx.id}',
            transactionId: tx.id,
            categoryId: catId,
            categoryName: catName,
            title: tx.title,
            amount: amountMajor,
            currency: tx.currency,
            date: tx.date,
            type: AnomalyType.robustZScore,
            explanation: '${roundedRatio}x your usual $catName expense (${amountMajor.toStringAsFixed(0)} vs median ${median.toStringAsFixed(0)})',
            severityRatio: roundedRatio,
          ));
        }
      }
    }

    final now = DateTime.now();
    final ninetyDaysAgo = now.subtract(const Duration(days: 90));

    final pastPayees = <String>{};
    final recentTxs = <TransactionEntity>[];

    for (final tx in expenses) {
      final identifier = (tx.payee ?? tx.title).trim().toLowerCase();
      if (tx.date.isBefore(ninetyDaysAgo)) {
        if (identifier.isNotEmpty) pastPayees.add(identifier);
      } else {
        recentTxs.add(tx);
      }
    }

    for (final tx in recentTxs) {
      final identifier = (tx.payee ?? tx.title).trim().toLowerCase();
      if (identifier.isNotEmpty && !pastPayees.contains(identifier) && (tx.amountMinor / 100.0) > 500000) {
        final catName = categoryMap[tx.categoryId] ?? 'Expense';
        final amountMajor = tx.amountMinor / 100.0;
        alerts.add(AnomalyAlertEntity(
          id: 'merchant_${tx.id}',
          transactionId: tx.id,
          categoryId: tx.categoryId,
          categoryName: catName,
          title: tx.title,
          amount: amountMajor,
          currency: tx.currency,
          date: tx.date,
          type: AnomalyType.newMerchant,
          explanation: 'New merchant detected: "$identifier" in $catName (${CurrencyFormatter.format(amountMajor.round(), currencyCode: tx.currency)})',
          severityRatio: 2.0,
        ));
      }
    }

    final Map<String, double> dailySpend = {};
    for (final tx in expenses) {
      final dayKey = '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}';
      dailySpend[dayKey] = (dailySpend[dayKey] ?? 0.0) + (tx.amountMinor / 100.0);
    }

    if (dailySpend.isNotEmpty) {
      final spends = dailySpend.values.toList();
      final avgDaily = spends.reduce((a, b) => a + b) / spends.length;

      for (final entry in dailySpend.entries) {
        if (entry.value > (avgDaily * 3.0) && avgDaily > 0) {
          final ratio = double.parse((entry.value / avgDaily).toStringAsFixed(1));
          alerts.add(AnomalyAlertEntity(
            id: 'velocity_${entry.key}',
            transactionId: 'day_${entry.key}',
            categoryId: 'all',
            categoryName: 'General',
            title: 'Spending Velocity Spike on ${entry.key}',
            amount: entry.value,
            currency: 'VND',
            date: DateTime.parse(entry.key),
            type: AnomalyType.velocitySpike,
            explanation: '${ratio}x your average daily spending rate (${entry.value.toStringAsFixed(0)} vs daily avg ${avgDaily.toStringAsFixed(0)})',
            severityRatio: ratio,
          ));
        }
      }
    }

    return alerts;
  }

  double _calculateMedian(List<double> sortedList) {
    if (sortedList.isEmpty) return 0.0;
    final middle = sortedList.length ~/ 2;
    if (sortedList.length % 2 == 1) {
      return sortedList[middle];
    } else {
      return (sortedList[middle - 1] + sortedList[middle]) / 2.0;
    }
  }

  Future<void> triggerAnomalyNotification(AnomalyAlertEntity alert) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'anomaly_alerts_channel',
      'AI Spending Anomalies',
      channelDescription: 'Alerts for unusual spending spikes and new merchants',
      importance: Importance.high,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    try {
      await _notificationsPlugin.show(
        alert.id.hashCode.abs() % 100000 + 700,
        '⚠️ Spending Anomaly Detected',
        alert.explanation,
        notificationDetails,
      );
    } catch (_) {}
  }
}
