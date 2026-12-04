enum DebtStatus {
  active,
  overdue,
  paidOff;

  String toJson() => name;
  static DebtStatus fromJson(String json) {
    return DebtStatus.values.firstWhere(
      (e) => e.name == json,
      orElse: () => DebtStatus.active,
    );
  }
}
