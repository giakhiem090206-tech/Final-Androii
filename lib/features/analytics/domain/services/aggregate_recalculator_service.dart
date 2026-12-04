import 'package:intl/intl.dart';
import '../../../transaction/domain/entities/transaction_entity.dart';
import '../../../transaction/domain/entities/transaction_type.dart';
import '../entities/monthly_aggregate_entity.dart';
import '../repositories/aggregate_repository.dart';

class AggregateRecalculatorService {
  final AggregateRepository? _aggregateRepository;

  AggregateRecalculatorService([this._aggregateRepository]);

  /// Computes monthly aggregates in-memory from a list of transactions.
  Map<String, MonthlyAggregateEntity> recalculateFromTransactions(List<TransactionEntity> transactions) {
    final Map<String, List<TransactionEntity>> groupedByMonth = {};

    for (final tx in transactions) {
      if (tx.isHidden) continue;
      final ym = DateFormat('yyyy-MM').format(tx.date);
      groupedByMonth.putIfAbsent(ym, () => []).add(tx);
    }

    final Map<String, MonthlyAggregateEntity> results = {};

    groupedByMonth.forEach((yearMonth, monthTxs) {
      int totalIncome = 0;
      int totalExpense = 0;
      final Map<String, int> catExpenses = {};
      final Map<String, int> catIncomes = {};
      final Map<String, int> dailyExpenses = {};
      final Map<String, int> dailyIncomes = {};

      for (final tx in monthTxs) {
        final dayStr = DateFormat('yyyy-MM-dd').format(tx.date);

        if (tx.type == TransactionType.income) {
          totalIncome += tx.amountMinor;
          catIncomes[tx.categoryId] = (catIncomes[tx.categoryId] ?? 0) + tx.amountMinor;
          dailyIncomes[dayStr] = (dailyIncomes[dayStr] ?? 0) + tx.amountMinor;
        } else if (tx.type == TransactionType.expense) {
          totalExpense += tx.amountMinor;
          catExpenses[tx.categoryId] = (catExpenses[tx.categoryId] ?? 0) + tx.amountMinor;
          dailyExpenses[dayStr] = (dailyExpenses[dayStr] ?? 0) + tx.amountMinor;
        }
      }

      final netSavings = totalIncome - totalExpense;

      results[yearMonth] = MonthlyAggregateEntity(
        yearMonth: yearMonth,
        totalIncomeMinor: totalIncome,
        totalExpenseMinor: totalExpense,
        netSavingsMinor: netSavings,
        categoryExpensesMinor: catExpenses,
        categoryIncomesMinor: catIncomes,
        dailyExpensesMinor: dailyExpenses,
        dailyIncomesMinor: dailyIncomes,
        transactionCount: monthTxs.length,
        updatedAt: DateTime.now(),
        currency: monthTxs.isNotEmpty ? monthTxs.first.currency : 'VND',
      );
    });

    return results;
  }

  /// Recalculates and persists all monthly aggregates for the specified userId.
  Future<void> recalculateAndSave(List<TransactionEntity> transactions, {String? userId}) async {
    if (_aggregateRepository == null) return;
    final aggregates = recalculateFromTransactions(transactions);
    for (final entry in aggregates.entries) {
      await _aggregateRepository.saveMonthlyAggregate(entry.value, userId: userId);
    }
  }

  /// Recalculates a specific target month and saves to Firestore.
  Future<MonthlyAggregateEntity> recalculateSingleMonth(
    String yearMonth,
    List<TransactionEntity> transactions, {
    String? userId,
  }) async {
    final monthTxs = transactions.where((tx) {
      if (tx.isHidden) return false;
      return DateFormat('yyyy-MM').format(tx.date) == yearMonth;
    }).toList();

    int totalIncome = 0;
    int totalExpense = 0;
    final Map<String, int> catExpenses = {};
    final Map<String, int> catIncomes = {};
    final Map<String, int> dailyExpenses = {};
    final Map<String, int> dailyIncomes = {};

    for (final tx in monthTxs) {
      final dayStr = DateFormat('yyyy-MM-dd').format(tx.date);
      if (tx.type == TransactionType.income) {
        totalIncome += tx.amountMinor;
        catIncomes[tx.categoryId] = (catIncomes[tx.categoryId] ?? 0) + tx.amountMinor;
        dailyIncomes[dayStr] = (dailyIncomes[dayStr] ?? 0) + tx.amountMinor;
      } else if (tx.type == TransactionType.expense) {
        totalExpense += tx.amountMinor;
        catExpenses[tx.categoryId] = (catExpenses[tx.categoryId] ?? 0) + tx.amountMinor;
        dailyExpenses[dayStr] = (dailyExpenses[dayStr] ?? 0) + tx.amountMinor;
      }
    }

    final entity = MonthlyAggregateEntity(
      yearMonth: yearMonth,
      totalIncomeMinor: totalIncome,
      totalExpenseMinor: totalExpense,
      netSavingsMinor: totalIncome - totalExpense,
      categoryExpensesMinor: catExpenses,
      categoryIncomesMinor: catIncomes,
      dailyExpensesMinor: dailyExpenses,
      dailyIncomesMinor: dailyIncomes,
      transactionCount: monthTxs.length,
      updatedAt: DateTime.now(),
      currency: monthTxs.isNotEmpty ? monthTxs.first.currency : 'VND',
    );

    if (_aggregateRepository != null) {
      await _aggregateRepository.saveMonthlyAggregate(entity, userId: userId);
    }

    return entity;
  }
}
