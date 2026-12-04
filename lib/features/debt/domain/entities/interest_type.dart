enum InterestType {
  none,
  flat,
  reducingBalance;

  String toJson() => name;
  static InterestType fromJson(String json) {
    return InterestType.values.firstWhere(
      (e) => e.name == json,
      orElse: () => InterestType.none,
    );
  }
}
