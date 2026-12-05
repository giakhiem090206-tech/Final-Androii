import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../../../core/utils/currency_formatter.dart';
import 'budget_calculation_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BudgetNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static Future<void> init() async {
    if (_isInitialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    try {
      await _notificationsPlugin.initialize(initSettings);
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _isInitialized = true;
    } catch (_) {
      // Plugin unavailable (e.g. unit tests / unsupported platform): thresholds are still tracked.
    }
  }

  static Future<void> checkAndNotifyThresholds({
    required BudgetSummary summary,
    required SharedPreferences prefs,
    String? categoryName,
  }) async {
    await init();

    final budgetId = summary.budget.id;
    final periodKey = '${summary.budget.startDate.toIso8601String()}_${summary.budget.endDate.toIso8601String()}';

    final key80 = 'budget_alert_80_${budgetId}_$periodKey';
    final key100 = 'budget_alert_100_${budgetId}_$periodKey';

    final fired80 = prefs.getBool(key80) ?? false;
    final fired100 = prefs.getBool(key100) ?? false;

    const androidDetails = AndroidNotificationDetails(
      'budget_threshold_alerts',
      'Budget Threshold Alerts',
      channelDescription: 'Alerts when budget reaches 80% and 100% usage',
      importance: Importance.high,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    final label = categoryName ?? summary.budget.categoryId ?? 'Total budget';

    final needs100 = summary.percentageUsed >= 100.0 && !fired100;
    final needs80 = summary.percentageUsed >= 80.0 && summary.percentageUsed < 100.0 && !fired80;
    if (!needs100 && !needs80) return;

    // Android 13+: a notification posted before the user grants POST_NOTIFICATIONS is silently
    // dropped. Don't mark the alert as sent until notifications are actually allowed, so it is
    // retried on the next budget update instead of being lost forever.
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    bool enabled = true;
    if (android != null) {
      try {
        enabled = await android.areNotificationsEnabled() ?? false;
      } on MissingPluginException {
        enabled = true; // unit tests / platforms without the plugin
      }
    }
    if (!enabled) return;

    if (needs100) {
      // Mark first so concurrent budget updates don't post the same alert twice.
      await prefs.setBool(key100, true);
      try {
        await _notificationsPlugin.show(
          budgetId.hashCode.abs() % 100000 + 100,
          '🚨 Budget exceeded: $label',
          'Spent ${summary.percentageUsed.toStringAsFixed(0)}% of your limit (${CurrencyFormatter.format(summary.spentAmount.round(), currencyCode: summary.budget.currency)} / ${CurrencyFormatter.format(summary.totalLimit.round(), currencyCode: summary.budget.currency)}).',
          notificationDetails,
        );
      } catch (_) {}
    } else if (needs80) {
      await prefs.setBool(key80, true);
      try {
        await _notificationsPlugin.show(
          budgetId.hashCode.abs() % 100000 + 200,
          '⚠️ Budget warning: $label',
          '${summary.percentageUsed.toStringAsFixed(0)}% used – ${CurrencyFormatter.format(summary.remainingAmount.round(), currencyCode: summary.budget.currency)} left this period.',
          notificationDetails,
        );
      } catch (_) {}
    }
  }
}
