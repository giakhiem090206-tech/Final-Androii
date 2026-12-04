import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/debt_repository_impl.dart';
import '../../domain/repositories/debt_repository.dart';
import '../../domain/services/amortization_calculator_service.dart';
import '../../domain/usecases/calculate_amortization_use_case.dart';
import '../../domain/usecases/create_debt_use_case.dart';
import '../../domain/usecases/get_debts_use_case.dart';
import '../../domain/usecases/record_repayment_use_case.dart';
import '../../domain/usecases/check_overdue_debts_use_case.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/repayment_entity.dart';
import '../../domain/entities/debt_direction.dart';
import '../../domain/entities/debt_status.dart';

// Repository Provider
final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  return DebtRepositoryImpl();
});

// Service Provider
final amortizationCalculatorServiceProvider = Provider<AmortizationCalculatorService>((ref) {
  return AmortizationCalculatorService();
});

// Use Case Providers
final createDebtUseCaseProvider = Provider<CreateDebtUseCase>((ref) {
  return CreateDebtUseCase(ref.watch(debtRepositoryProvider));
});

final getDebtsUseCaseProvider = Provider<GetDebtsUseCase>((ref) {
  return GetDebtsUseCase(ref.watch(debtRepositoryProvider));
});

final recordRepaymentUseCaseProvider = Provider<RecordRepaymentUseCase>((ref) {
  return RecordRepaymentUseCase(ref.watch(debtRepositoryProvider));
});

final calculateAmortizationUseCaseProvider = Provider<CalculateAmortizationUseCase>((ref) {
  return CalculateAmortizationUseCase(ref.watch(amortizationCalculatorServiceProvider));
});

final checkOverdueDebtsUseCaseProvider = Provider<CheckOverdueDebtsUseCase>((ref) {
  return CheckOverdueDebtsUseCase(ref.watch(debtRepositoryProvider));
});

// Streams
final debtsStreamProvider = StreamProvider<List<DebtEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final useCase = ref.watch(getDebtsUseCaseProvider);
  if (user == null) return Stream.value(const <DebtEntity>[]);
  // Fire-and-forget status refresh; must not break the stream if it fails (e.g. offline).
  Future(() => ref.read(checkOverdueDebtsUseCaseProvider).call(userId: user.uid)).catchError((Object _) {});
  return useCase.watch(userId: user.uid);
});

final debtRepaymentsStreamProvider = StreamProvider.family<List<RepaymentEntity>, String>((ref, debtId) {
  final repo = ref.watch(debtRepositoryProvider);
  return repo.watchRepayments(debtId);
});

// Filter State & Notifier
class DebtFilterState {
  final String searchQuery;
  final DebtDirection? directionFilter;
  final DebtStatus? statusFilter;

  const DebtFilterState({
    this.searchQuery = '',
    this.directionFilter,
    this.statusFilter,
  });

  DebtFilterState copyWith({
    String? searchQuery,
    DebtDirection? directionFilter,
    bool clearDirection = false,
    DebtStatus? statusFilter,
    bool clearStatus = false,
  }) {
    return DebtFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      directionFilter: clearDirection ? null : (directionFilter ?? this.directionFilter),
      statusFilter: clearStatus ? null : (statusFilter ?? this.statusFilter),
    );
  }
}

class DebtFilterNotifier extends StateNotifier<DebtFilterState> {
  DebtFilterNotifier() : super(const DebtFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setDirectionFilter(DebtDirection? direction) {
    state = state.copyWith(directionFilter: direction, clearDirection: direction == null);
  }

  void setStatusFilter(DebtStatus? status) {
    state = state.copyWith(statusFilter: status, clearStatus: status == null);
  }

  void clearFilters() {
    state = const DebtFilterState();
  }
}

final debtFilterProvider = StateNotifierProvider<DebtFilterNotifier, DebtFilterState>((ref) {
  return DebtFilterNotifier();
});

final filteredDebtsProvider = Provider<List<DebtEntity>>((ref) {
  final debtsAsync = ref.watch(debtsStreamProvider);
  final filter = ref.watch(debtFilterProvider);

  return debtsAsync.maybeWhen(
    data: (debts) {
      return debts.where((debt) {
        if (filter.searchQuery.isNotEmpty) {
          final q = filter.searchQuery.toLowerCase();
          final titleMatch = debt.title.toLowerCase().contains(q);
          final counterpartyMatch = debt.counterparty.toLowerCase().contains(q);
          if (!titleMatch && !counterpartyMatch) return false;
        }

        if (filter.directionFilter != null && debt.direction != filter.directionFilter) {
          return false;
        }

        if (filter.statusFilter != null && debt.status != filter.statusFilter) {
          return false;
        }

        return true;
      }).toList();
    },
    orElse: () => [],
  );
});
