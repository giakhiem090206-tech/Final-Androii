import '../entities/recurring_rule_entity.dart';

abstract class RecurringRepository {
  Stream<List<RecurringRuleEntity>> watchRecurringRules({String? userId});
  Future<List<RecurringRuleEntity>> getRecurringRules({String? userId});
  Future<RecurringRuleEntity?> getRecurringRuleById(String id, {String? userId});
  Future<void> createRecurringRule(RecurringRuleEntity rule, {String? userId});
  Future<void> updateRecurringRule(RecurringRuleEntity rule, {String? userId});
  Future<void> deleteRecurringRule(String id, {String? userId});
  Future<void> markAsPaid(String id, {String? userId});
}
