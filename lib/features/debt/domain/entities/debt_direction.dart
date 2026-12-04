enum DebtDirection {
  borrowed, // I borrowed from someone/bank (Liability)
  lent;     // I lent money to someone (Asset)

  String toJson() => name;
  static DebtDirection fromJson(String json) {
    return DebtDirection.values.firstWhere(
      (e) => e.name == json,
      orElse: () => DebtDirection.borrowed,
    );
  }
}
