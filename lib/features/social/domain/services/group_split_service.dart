import '../entities/expense_split_entity.dart';
import '../entities/group_expense_entity.dart';

class GroupSplitService {
  static List<ExpenseSplitEntity> calculateSplits({
    required double totalAmount,
    required SplitMethod method,
    required List<String> memberUids,
    List<ExpenseSplitEntity>? initialSplits,
    int decimalPlaces = 0,
  }) {
    if (memberUids.isEmpty) return [];

    switch (method) {
      case SplitMethod.splitEqually:
        final count = memberUids.length;
        if (count == 0) return [];
        final rawShare = totalAmount / count;

        if (decimalPlaces == 0) {
          final baseShare = rawShare.floor();
          final remainder = (totalAmount - (baseShare * count)).round();

          return List.generate(count, (index) {
            final extra = index < remainder ? 1.0 : 0.0;
            final amount = (baseShare + extra).toDouble();
            return ExpenseSplitEntity(
              uid: memberUids[index],
              amount: amount,
              percentage: 100.0 / count,
              shares: 1.0,
            );
          });
        } else {
          final baseShare = (rawShare * 100).floor() / 100.0;
          final totalMinor = (totalAmount * 100).round();
          final baseMinor = (baseShare * 100).round();
          final remainderMinor = totalMinor - (baseMinor * count);

          return List.generate(count, (index) {
            final extraMinor = index < remainderMinor ? 1 : 0;
            final amount = (baseMinor + extraMinor) / 100.0;
            return ExpenseSplitEntity(
              uid: memberUids[index],
              amount: amount,
              percentage: 100.0 / count,
              shares: 1.0,
            );
          });
        }

      case SplitMethod.exactAmounts:
        if (initialSplits != null && initialSplits.isNotEmpty) {
          return initialSplits;
        }
        return calculateSplits(
          totalAmount: totalAmount,
          method: SplitMethod.splitEqually,
          memberUids: memberUids,
          decimalPlaces: decimalPlaces,
        );

      case SplitMethod.percentage:
        if (initialSplits != null && initialSplits.isNotEmpty) {
          return initialSplits.map((s) {
            final amount = decimalPlaces == 0
                ? (totalAmount * (s.percentage / 100.0)).round().toDouble()
                : double.parse((totalAmount * (s.percentage / 100.0)).toStringAsFixed(2));
            return s.copyWith(amount: amount);
          }).toList();
        }
        final pct = 100.0 / memberUids.length;
        return memberUids.map((uid) {
          final amount = decimalPlaces == 0
              ? (totalAmount * (pct / 100.0)).round().toDouble()
              : double.parse((totalAmount * (pct / 100.0)).toStringAsFixed(2));
          return ExpenseSplitEntity(
            uid: uid,
            amount: amount,
            percentage: pct,
            shares: 1.0,
          );
        }).toList();

      case SplitMethod.shares:
        if (initialSplits != null && initialSplits.isNotEmpty) {
          final totalShares = initialSplits.fold(0.0, (sum, s) => sum + s.shares);
          if (totalShares <= 0) return initialSplits;
          return initialSplits.map((s) {
            final raw = totalAmount * (s.shares / totalShares);
            final amount = decimalPlaces == 0 ? raw.round().toDouble() : double.parse(raw.toStringAsFixed(2));
            final percentage = (s.shares / totalShares) * 100.0;
            return s.copyWith(amount: amount, percentage: percentage);
          }).toList();
        }
        return calculateSplits(
          totalAmount: totalAmount,
          method: SplitMethod.splitEqually,
          memberUids: memberUids,
          decimalPlaces: decimalPlaces,
        );
    }
  }
}
