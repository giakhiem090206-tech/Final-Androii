import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/social/domain/entities/group_expense_entity.dart';
import 'package:final_app/features/social/domain/services/group_split_service.dart';
import 'package:final_app/features/social/domain/services/settle_up_service.dart';

void main() {
  group('GroupSplitService & SettleUpService Unit Tests', () {
    test('Split equally with rounding (VND has no decimals)', () {
      final memberUids = ['user1', 'user2', 'user3'];
      final totalAmount = 100000.0; // 100,000 VND

      final splits = GroupSplitService.calculateSplits(
        totalAmount: totalAmount,
        method: SplitMethod.splitEqually,
        memberUids: memberUids,
        decimalPlaces: 0,
      );

      expect(splits.length, 3);

      // Sum of splits must equal totalAmount exactly
      final sumSplits = splits.fold(0.0, (sum, s) => sum + s.amount);
      expect(sumSplits, totalAmount);

      for (final split in splits) {
        expect(split.amount, closeTo(33333.33, 1.0));
      }
    });

    test('Greedy settle-up algorithm with multi-member balances', () {
      final memberUids = ['u1', 'u2', 'u3'];

      final expenses = [
        GroupExpenseEntity(
          id: 'exp1',
          groupId: 'group1',
          title: 'Dinner',
          amount: 300000.0,
          currency: 'VND',
          paidByUid: 'u1',
          date: DateTime.now(),
          splitMethod: SplitMethod.splitEqually,
          splits: GroupSplitService.calculateSplits(
            totalAmount: 300000.0,
            method: SplitMethod.splitEqually,
            memberUids: memberUids,
            decimalPlaces: 0,
          ),
          category: 'Food',
        ),
      ];

      final settlements = SettleUpService.calculateSettlements(
        groupId: 'group1',
        currency: 'VND',
        expenses: expenses,
        existingSettlements: [],
        memberUids: memberUids,
        decimalPlaces: 0,
      );

      expect(settlements.length, 2);

      for (final s in settlements) {
        expect(s.payeeUid, 'u1');
        expect(s.amount, 100000.0);
        expect(memberUids.contains(s.payerUid), true);
      }
    });
  });
}
