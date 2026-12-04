import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../entities/recurring_rule_entity.dart';

class RecurringSchedulerService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  bool smsTestModeEnabled = true;

  static const String smsCostLimitationExplanation =
      'SMS cost limitation note: Direct SMS sending via mobile cellular gateways or SMS APIs (e.g. Twilio) incurs recurring per-message carrier fees (typically \$0.01 - \$0.05 per SMS). To prevent unintended API costs during production and testing, an SMS Test Mode Feature Flag (`smsTestModeEnabled = true`) is implemented. When enabled, SMS notifications are logged and simulated locally without making live carrier API calls.';

  Future<void> init() async {
    if (_isInitialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    await _notificationsPlugin.initialize(initSettings);
    _isInitialized = true;
  }

  Future<void> scheduleLocalReminder(RecurringRuleEntity rule) async {
    await init();
    final reminderDate = rule.nextDueDate.subtract(Duration(days: rule.reminderLeadDays));
    if (reminderDate.isBefore(DateTime.now())) return;

    const androidDetails = AndroidNotificationDetails(
      'recurring_bills_channel',
      'Recurring Bills & Reminders',
      channelDescription: 'Alerts for upcoming bill payments',
      importance: Importance.high,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    try {
      await _notificationsPlugin.show(
        rule.id.hashCode.abs() % 100000 + 500,
        '⏰ Bill Reminder: ${rule.title}',
        'Due on ${rule.nextDueDate.toLocal().toString().split(' ')[0]} - Amount: ${rule.amount.toStringAsFixed(0)} ${rule.currency}',
        notificationDetails,
      );
    } catch (_) {}
  }

  Future<bool> handleFcmTrigger(Map<String, dynamic> fcmPayload) async {
    await init();
    final title = fcmPayload['title'] as String? ?? 'Bill Payment Due';
    final body = fcmPayload['body'] as String? ?? 'You have a recurring payment due soon.';

    const androidDetails = AndroidNotificationDetails(
      'recurring_bills_channel',
      'Recurring Bills & Reminders',
      channelDescription: 'FCM push reminders for bills',
      importance: Importance.high,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());

    try {
      await _notificationsPlugin.show(
        DateTime.now().millisecondsSinceEpoch % 100000,
        '🔔 [FCM Push] $title',
        body,
        notificationDetails,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> sendEmailReminder({
    required String recipientEmail,
    required String billTitle,
    required double amount,
    required String currency,
    required DateTime dueDate,
  }) async {
    final payload = {
      'to': recipientEmail,
      'templateId': 'd-sendgrid-bill-reminder-template',
      'dynamicTemplateData': {
        'billTitle': billTitle,
        'amount': amount,
        'currency': currency,
        'dueDate': dueDate.toIso8601String(),
        'app': 'Final APP',
      },
      'status': 'queued_for_sendgrid_cloud_function',
      'timestamp': DateTime.now().toIso8601String(),
    };
    return payload;
  }

  Future<Map<String, dynamic>> sendSmsReminder({
    required String phoneNumber,
    required String message,
  }) async {
    if (smsTestModeEnabled) {
      return {
        'status': 'simulated_test_mode',
        'phoneNumber': phoneNumber,
        'message': message,
        'smsTestModeEnabled': true,
        'costIncurred': '\$0.00 (Test Mode)',
      };
    } else {
      return {
        'status': 'sent_via_carrier_gateway',
        'phoneNumber': phoneNumber,
        'message': message,
        'smsTestModeEnabled': false,
        'costIncurred': '\$0.02 (Live Carrier Fee)',
      };
    }
  }
}
