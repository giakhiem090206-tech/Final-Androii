import '../services/budget_calculation_service.dart';
import '../services/budget_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EvaluateBudgetThresholdsUseCase {
  Future<void> execute({
    required BudgetSummary summary,
    required SharedPreferences prefs,
    String? categoryName,
  }) async {
    await BudgetNotificationService.checkAndNotifyThresholds(
      summary: summary,
      prefs: prefs,
      categoryName: categoryName,
    );
  }
}
