import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_source.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../automation/domain/services/auto_classifier_service.dart';

class BankNotificationParser {
  final AutoClassifierService _classifier;

  BankNotificationParser({AutoClassifierService? classifier})
      : _classifier = classifier ?? AutoClassifierService();

  /// Parses bank SMS or push notification text into a TransactionEntity.
  /// Example SMS: "VCB: Tai khoan 0071001234567 bien dong -150,000VND luc 12-10-2023 14:30. SD: 5,432,000VND. Ref: Mua hang Shopee"
  TransactionEntity? parseNotification(String notificationText, String senderName) {
    final text = notificationText.toLowerCase();

    // Extract the first amount together with its sign, e.g. "-150,000VND" / "+5,000,000 VND".
    final amountRegExp = RegExp(r'([+-])?\s*([0-9][0-9.,]*)\s*(vnd|đ)', caseSensitive: false);
    final match = amountRegExp.firstMatch(notificationText);
    if (match == null) return null;

    // Sign attached to the amount decides the type; dates like "12-10-2023" must not be mistaken for it.
    final sign = match.group(1);
    final bool isIncome;
    if (sign == '+') {
      isIncome = true;
    } else if (sign == '-') {
      isIncome = false;
    } else {
      isIncome = text.contains('nhan') || text.contains('credited') || text.contains('ghi co');
    }

    final amountVnd = int.tryParse(match.group(2)!.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amountVnd <= 0) return null;
    final amountMinor = amountVnd * 100; // app-wide convention: major units x 100

    // Extract merchant/title/ref
    String title = 'Notification Transaction ($senderName)';
    String? payee;

    if (text.contains('ref:') || text.contains('nd:')) {
      final parts = notificationText.split(RegExp(r'(ref:|nd:)', caseSensitive: false));
      if (parts.length > 1) {
        title = parts.last.split('.').first.trim();
        payee = title;
      }
    } else {
      payee = senderName;
    }

    final category = _classifier.classify(title, payee ?? senderName);

    return TransactionEntity(
      id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      amountMinor: amountMinor,
      currency: 'VND',
      categoryId: category,
      source: TransactionSource.import,
      type: isIncome ? TransactionType.income : TransactionType.expense,
      date: DateTime.now(),
      payee: payee,
      note: 'Parsed from $senderName notification',
    );
  }
}
