import '../entities/monthly_aggregate_entity.dart';

abstract class AggregateRepository {
  Future<MonthlyAggregateEntity?> getMonthlyAggregate(String yearMonth, {String? userId});
  Stream<MonthlyAggregateEntity?> watchMonthlyAggregate(String yearMonth, {String? userId});
  Future<List<MonthlyAggregateEntity>> getAggregatesRange(List<String> yearMonths, {String? userId});
  Stream<List<MonthlyAggregateEntity>> watchAllAggregates({String? userId});
  Future<void> saveMonthlyAggregate(MonthlyAggregateEntity aggregate, {String? userId});
  Future<void> deleteMonthlyAggregate(String yearMonth, {String? userId});
}
