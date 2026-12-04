import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/recurring_repository_impl.dart';
import '../../domain/repositories/recurring_repository.dart';
import '../../domain/entities/recurring_rule_entity.dart';
import '../../domain/services/recurring_scheduler_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) {
  return RecurringRepositoryImpl();
});

final recurringSchedulerServiceProvider = Provider<RecurringSchedulerService>((ref) {
  return RecurringSchedulerService();
});

final smsTestModeProvider = StateProvider<bool>((ref) => true);

final recurringRulesStreamProvider = StreamProvider<List<RecurringRuleEntity>>((ref) {
  final user = ref.watch(currentUserProvider);
  final repo = ref.watch(recurringRepositoryProvider);
  return repo.watchRecurringRules(userId: user?.uid);
});

final dueSoonRecurringRulesProvider = Provider<AsyncValue<List<RecurringRuleEntity>>>((ref) {
  final rulesAsync = ref.watch(recurringRulesStreamProvider);
  return rulesAsync.whenData((rules) {
    final now = DateTime.now();
    return rules.where((rule) {
      final difference = rule.nextDueDate.difference(now).inDays;
      return difference <= rule.reminderLeadDays || rule.nextDueDate.isBefore(now);
    }).toList();
  });
});
