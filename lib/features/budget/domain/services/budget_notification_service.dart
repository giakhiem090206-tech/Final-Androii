import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

    final categoryName = summary.budget.categoryId ?? 'Total Budget';

    if (summary.percentageUsed >= 100.0 && !fired100) {
      // Mark first so an alert is never repeated for the same period, even if showing fails.
      await prefs.setBool(key100, true);
      try {
        await _notificationsPlugin.show(
          budgetId.hashCode.abs() % 100000 + 100,
          '🚨 Budget Exceeded: $categoryName',
          'You have reached 100% of your budget limit (${summary.totalLimit.toStringAsFixed(0)} ${summary.budget.currency}).',
          notificationDetails,
        );
      } catch (_) {}
    } else if (summary.percentageUsed >= 80.0 && summary.percentageUsed < 100.0 && !fired80) {
      await prefs.setBool(key80, true);
      try {
        await _notificationsPlugin.show(
          budgetId.hashCode.abs() % 100000 + 200,
          '⚠️ Budget Warning: $categoryName',
          'You have reached 80% of your budget limit (${summary.percentageUsed.toStringAsFixed(1)}% used).',
          notificationDetails,
        );
      } catch (_) {}
    }
  }
}
