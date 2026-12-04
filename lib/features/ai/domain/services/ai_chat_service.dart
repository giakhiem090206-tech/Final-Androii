import 'dart:async';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../../../budget/domain/entities/budget_entity.dart';
import '../../../recurring/domain/entities/recurring_rule_entity.dart';

class ChatMessage {
  final String id;
  final String sender;
  final String text;
  final DateTime timestamp;
  final bool hasDisclaimer;

  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.hasDisclaimer = false,
  });
}

class AiChatService {
  static const String privacyAndAiStatement =
      'Privacy & AI Transparency Statement: Final APP processes your financial data locally on-device for predictions, anomaly detection, and summaries. When utilizing cloud-based AI advisor chat or generating personalized saving tips, strictly anonymized aggregates (category totals, trend percentages, and budget health metrics — with zero names, notes, payee strings, or bank account numbers) are transmitted over TLS encrypted channels to server-side LLM APIs. No personally identifiable financial logs or raw transactions leave your device without explicit context and anonymization.';

  static const String investmentDisclaimer =
      '\n\nDisclaimer: This information is for educational purposes only and does not constitute professional financial or investment advice. Please consult a licensed financial advisor before making any investment decisions.';

  int _requestCount = 0;
  DateTime _lastReset = DateTime.now();

  bool checkRateLimit() {
    final now = DateTime.now();
    if (now.difference(_lastReset).inMinutes > 1) {
      _requestCount = 0;
      _lastReset = now;
    }
    if (_requestCount >= 15) {
      return false;
    }
    _requestCount++;
    return true;
  }

  Map<String, double> getSpendingByCategory(List<TransactionEntity> transactions) {
    final Map<String, double> totals = {};
    for (final tx in transactions) {
      if (tx.type == TransactionType.expense && !tx.isHidden) {
        totals[tx.categoryId] = (totals[tx.categoryId] ?? 0.0) + (tx.amountMinor / 100.0);
      }
    }
    return totals;
  }

  List<Map<String, dynamic>> getBudgetStatus(List<BudgetEntity> budgets, List<TransactionEntity> transactions) {
    return budgets.map((b) {
      double spent = 0.0;
      for (final tx in transactions) {
        if (tx.type == TransactionType.expense && !tx.isHidden && tx.categoryId == b.categoryId) {
          if (!tx.date.isBefore(b.startDate) && !tx.date.isAfter(b.endDate)) {
            spent += tx.amountMinor / 100.0;
          }
        }
      }
      final pct = b.limitAmount > 0 ? (spent / b.limitAmount) * 100 : 0.0;
      return {
        'categoryId': b.categoryId ?? 'General',
        'limit': b.limitAmount,
        'spent': spent,
        'percentage': double.parse(pct.toStringAsFixed(1)),
      };
    }).toList();
  }

  List<Map<String, dynamic>> getUpcomingBills(List<RecurringRuleEntity> rules) {
    return rules.where((r) => !r.isPaid).map((r) => {
      'title': r.title,
      'amount': r.amount,
      'dueDate': r.nextDueDate.toIso8601String().split('T')[0],
      'frequency': r.frequency.name,
    }).toList();
  }

  Map<String, dynamic> simulateSaving({
    required double monthlyContribution,
    required int months,
    double annualInterestRate = 0.06,
  }) {
    double totalSaved = 0.0;
    final monthlyRate = annualInterestRate / 12.0;
    for (int i = 0; i < months; i++) {
      totalSaved = (totalSaved + monthlyContribution) * (1 + monthlyRate);
    }
    return {
      'months': months,
      'monthlyContribution': monthlyContribution,
      'projectedTotal': double.parse(totalSaved.toStringAsFixed(2)),
      'interestEarned': double.parse((totalSaved - (monthlyContribution * months)).toStringAsFixed(2)),
    };
  }

  Future<ChatMessage> processUserQuery({
    required String query,
    required List<TransactionEntity> transactions,
    required List<BudgetEntity> budgets,
    required List<RecurringRuleEntity> recurringRules,
  }) async {
    if (!checkRateLimit()) {
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        sender: 'ai',
        text: 'Rate limit exceeded. Please wait a moment before sending another request.',
        timestamp: DateTime.now(),
      );
    }

    await Future.delayed(const Duration(milliseconds: 700));

    final qLower = query.toLowerCase();
    String responseText = '';
    bool needsDisclaimer = false;

    if (qLower.contains('spend') || qLower.contains('category') || qLower.contains('how much')) {
      final spending = getSpendingByCategory(transactions);
      final buffer = StringBuffer('Here is your spending breakdown by category:\n');
      spending.forEach((cat, amt) {
        buffer.writeln('- $cat: ${amt.toStringAsFixed(0)} VND');
      });
      responseText = buffer.toString();
    } else if (qLower.contains('budget') || qLower.contains('limit')) {
      final statuses = getBudgetStatus(budgets, transactions);
      if (statuses.isEmpty) {
        responseText = 'You have no active budgets configured currently.';
      } else {
        final buffer = StringBuffer('Here is your current budget status:\n');
        for (final b in statuses) {
          buffer.writeln('- ${b['categoryId']}: ${b['spent']} / ${b['limit']} VND (${b['percentage']}%)');
        }
        responseText = buffer.toString();
      }
    } else if (qLower.contains('bill') || qLower.contains('upcoming') || qLower.contains('recurring')) {
      final bills = getUpcomingBills(recurringRules);
      if (bills.isEmpty) {
        responseText = 'No upcoming unpaid bills found.';
      } else {
        final buffer = StringBuffer('Here are your upcoming bills:\n');
        for (final bill in bills) {
          buffer.writeln('- ${bill['title']}: ${bill['amount']} VND due on ${bill['dueDate']}');
        }
        responseText = buffer.toString();
      }
    } else if (qLower.contains('save') || qLower.contains('simulate') || qLower.contains('invest')) {
      final sim = simulateSaving(monthlyContribution: 2000000, months: 12);
      responseText = 'Simulation result for saving 2,000,000 VND/month for 12 months (6% APY):\n- Projected Total: ${sim['projectedTotal']} VND\n- Interest Earned: ${sim['interestEarned']} VND';
      if (qLower.contains('invest') || qLower.contains('stock') || qLower.contains('buy') || qLower.contains('sell')) {
        needsDisclaimer = true;
        responseText += investmentDisclaimer;
      }
    } else {
      responseText = 'Hello! I am your AI Financial Advisor. I can help you analyze spending, check budget pacing, review upcoming bills, or simulate savings strategies. How can I assist you today?';
    }

    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      sender: 'ai',
      text: responseText,
      timestamp: DateTime.now(),
      hasDisclaimer: needsDisclaimer,
    );
  }
}
