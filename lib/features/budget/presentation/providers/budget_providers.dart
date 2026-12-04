import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/currency/presentation/providers/currency_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../transaction/presentation/providers/transaction_providers.dart';
import '../../data/repositories/budget_repository_impl.dart';
import '../../domain/entities/budget_entity.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/services/budget_calculation_service.dart';
import '../../domain/usecases/create_budget_use_case.dart';
import '../../domain/usecases/get_budgets_use_case.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepositoryImpl();
});

final createBudgetUseCaseProvider = Provider<CreateBudgetUseCase>((ref) {
  return CreateBudgetUseCase(ref.watch(budgetRepositoryProvider));
});

final getBudgetsUseCaseProvider = Provider<GetBudgetsUseCase>((ref) {
  return GetBudgetsUseCase(ref.watch(budgetRepositoryProvider));
});

final budgetCalculationServiceProvider = Provider<BudgetCalculationService>((ref) {
  return BudgetCalculationService();
});

final budgetsStreamProvider = StreamProvider<List<BudgetEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final useCase = ref.watch(getBudgetsUseCaseProvider);
  return useCase.watch(userId: user?.uid);
});

final budgetSummariesProvider = Provider<AsyncValue<List<BudgetSummary>>>((ref) {
  final budgetsAsync = ref.watch(budgetsStreamProvider);
  final transactionsAsync = ref.watch(transactionsStreamProvider);
  final exchangeRatesAsync = ref.watch(exchangeRatesProvider);
  final calculationService = ref.watch(budgetCalculationServiceProvider);

  if (budgetsAsync.isLoading || transactionsAsync.isLoading) {
    return const AsyncValue.loading();
  }
  if (budgetsAsync.hasError) {
    return AsyncValue.error(budgetsAsync.error!, budgetsAsync.stackTrace ?? StackTrace.current);
  }
  if (transactionsAsync.hasError) {
    return AsyncValue.error(transactionsAsync.error!, transactionsAsync.stackTrace ?? StackTrace.current);
  }

  final budgets = budgetsAsync.value ?? [];
  final transactions = transactionsAsync.value ?? [];
  final exchangeRates = exchangeRatesAsync.value ?? <String, double>{};

  final summaries = budgets
      .map((budget) => calculationService.calculateSummary(
            budget: budget,
            transactions: transactions,
            exchangeRates: exchangeRates,
          ))
      .toList();

  return AsyncValue.data(summaries);
});
