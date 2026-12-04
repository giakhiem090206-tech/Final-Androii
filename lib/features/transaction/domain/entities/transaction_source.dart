enum TransactionSource {
  manual,
  voice,
  ocr,
  import;

  String toJson() => name;

  static TransactionSource fromJson(String json) {
    return TransactionSource.values.firstWhere(
      (e) => e.name == json,
      orElse: () => TransactionSource.manual,
    );
  }
}
