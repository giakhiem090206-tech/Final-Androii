import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/investment_entity.dart';
import '../../domain/repositories/investment_repository.dart';
import '../../data/repositories/investment_repository_impl.dart';

final investmentRepositoryProvider = Provider<InvestmentRepository>((ref) {
  ref.watch(currentUserProvider); // new repository (and storage key) per signed-in user
  return InvestmentRepositoryImpl();
});

final investmentsProvider = StateNotifierProvider<InvestmentsNotifier, AsyncValue<List<InvestmentEntity>>>((ref) {
  final repo = ref.watch(investmentRepositoryProvider);
  return InvestmentsNotifier(repo);
});

class InvestmentsNotifier extends StateNotifier<AsyncValue<List<InvestmentEntity>>> {
  final InvestmentRepository _repository;

  InvestmentsNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadInvestments();
  }

  Future<void> loadInvestments() async {
    try {
      state = const AsyncValue.loading();
      final items = await _repository.getInvestments();
      state = AsyncValue.data(items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addInvestment(InvestmentEntity investment) async {
    await _repository.addInvestment(investment);
    await loadInvestments();
  }

  Future<void> updateInvestment(InvestmentEntity investment) async {
    await _repository.updateInvestment(investment);
    await loadInvestments();
  }

  Future<void> deleteInvestment(String id) async {
    await _repository.deleteInvestment(id);
    await loadInvestments();
  }

  Future<void> refreshPrices() async {
    await _repository.refreshPrices();
    await loadInvestments();
  }
}
