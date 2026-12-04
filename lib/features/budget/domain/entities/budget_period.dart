enum BudgetPeriod {
  weekly,
  monthly,
  custom;

  String toJson() => name;

  static BudgetPeriod fromJson(String json) {
    return BudgetPeriod.values.firstWhere(
      (e) => e.name.toLowerCase() == json.toLowerCase(),
      orElse: () => BudgetPeriod.monthly,
    );
  }
}
