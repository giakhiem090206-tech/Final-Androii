import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../entities/debt_entity.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class DebtReminderService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _isInitialized = false;

  static Future<void> init() async {
    if (_isInitialized) return;
    try {
      tz.initializeTimeZones();
    } catch (_) {}

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initSettings);
    _isInitialized = true;
  }

  static Future<void> scheduleDebtReminder(DebtEntity debt, {int daysBefore = 3}) async {
    await init();

    final reminderDate = debt.dueDate.subtract(Duration(days: daysBefore));
    if (reminderDate.isBefore(DateTime.now())) return;

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'debt_reminders',
        'Debt Reminders',
        channelDescription: 'Reminders for upcoming loan and debt due dates',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final notificationId = debt.id.hashCode.abs() % 100000;

    try {
      await _notificationsPlugin.zonedSchedule(
        notificationId,
        'Upcoming Due Date: ${debt.title}',
        'Payment of ${debt.currency} for ${debt.counterparty} is due in $daysBefore days (${debt.dueDate.toLocal().toString().split(' ')[0]}).',
        tz.TZDateTime.from(reminderDate, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Fallback or ignore if exact alarms not permitted
    }
  }

  static Future<void> cancelReminder(String debtId) async {
    final notificationId = debtId.hashCode.abs() % 100000;
    await _notificationsPlugin.cancel(notificationId);
  }
}
