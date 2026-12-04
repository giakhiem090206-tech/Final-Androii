enum RecurringFrequency {
  daily,
  weekly,
  monthly,
  yearly,
  custom;

  String toJson() => name;

  static RecurringFrequency fromJson(String json) {
    return RecurringFrequency.values.firstWhere(
      (e) => e.name.toLowerCase() == json.toLowerCase(),
      orElse: () => RecurringFrequency.monthly,
    );
  }
}
