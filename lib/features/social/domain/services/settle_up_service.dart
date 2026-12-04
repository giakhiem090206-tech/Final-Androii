import '../entities/group_expense_entity.dart';
import '../entities/settlement_transaction_entity.dart';

class SettleUpService {
  static List<SettlementTransactionEntity> calculateSettlements({
    required String groupId,
    required String currency,
    required List<GroupExpenseEntity> expenses,
    required List<SettlementTransactionEntity> existingSettlements,
    required List<String> memberUids,
    int decimalPlaces = 0,
  }) {
    final Map<String, double> balances = {};
    for (final uid in memberUids) {
      balances[uid] = 0.0;
    }

    for (final expense in expenses) {
      balances[expense.paidByUid] = (balances[expense.paidByUid] ?? 0.0) + expense.amount;
      for (final split in expense.splits) {
        balances[split.uid] = (balances[split.uid] ?? 0.0) - split.amount;
      }
    }

    for (final s in existingSettlements) {
      balances[s.payerUid] = (balances[s.payerUid] ?? 0.0) + s.amount;
      balances[s.payeeUid] = (balances[s.payeeUid] ?? 0.0) - s.amount;
    }

    final List<_MemberBalance> debtors = [];
    final List<_MemberBalance> creditors = [];

    balances.forEach((uid, balance) {
      final rounded = decimalPlaces == 0 ? balance.roundToDouble() : double.parse(balance.toStringAsFixed(2));
      const epsilon = 0.01;
      if (rounded < -epsilon) {
         debtors.add(_MemberBalance(uid, -rounded));
      } else if (rounded > epsilon) {
        creditors.add(_MemberBalance(uid, rounded));
      }
    });

    debtors.sort((a, b) => b.amount.compareTo(a.amount));
    creditors.sort((a, b) => b.amount.compareTo(a.amount));

    final List<SettlementTransactionEntity> settlements = [];
    int dIndex = 0;
    int cIndex = 0;

    while (dIndex < debtors.length && cIndex < creditors.length) {
      final debtor = debtors[dIndex];
      final creditor = creditors[cIndex];

      final settleAmount = debtor.amount < creditor.amount ? debtor.amount : creditor.amount;

      if (settleAmount > 0.001) {
        settlements.add(
          SettlementTransactionEntity(
            id: 'settle_${DateTime.now().millisecondsSinceEpoch}_${settlements.length}',
            groupId: groupId,
            payerUid: debtor.uid,
            payeeUid: creditor.uid,
            amount: decimalPlaces == 0 ? settleAmount.roundToDouble() : double.parse(settleAmount.toStringAsFixed(2)),
            currency: currency,
            date: DateTime.now(),
            note: 'Auto settle-up suggestion',
          ),
        );
      }

      debtor.amount -= settleAmount;
      creditor.amount -= settleAmount;

      if (debtor.amount <= 0.001) {
        dIndex++;
      }
      if (creditor.amount <= 0.001) {
        cIndex++;
      }
    }

    return settlements;
  }
}

class _MemberBalance {
  final String uid;
  double amount;
  _MemberBalance(this.uid, this.amount);
}
