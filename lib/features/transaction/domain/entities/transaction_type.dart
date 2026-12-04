enum TransactionType {
  expense,
  income,
  transfer;

  String toJson() => name;

  static TransactionType fromJson(String json) {
    return TransactionType.values.firstWhere(
      (e) => e.name == json,
      orElse: () => TransactionType.expense,
    );
  }
}
