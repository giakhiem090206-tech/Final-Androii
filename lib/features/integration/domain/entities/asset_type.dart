enum AssetType {
  stock,
  crypto,
  gold,
  realEstate,
  savingsDeposit;

  String get displayName {
    switch (this) {
      case AssetType.stock:
        return 'Stocks (Cổ phiếu)';
      case AssetType.crypto:
        return 'Cryptocurrency';
      case AssetType.gold:
        return 'Gold (Vàng)';
      case AssetType.realEstate:
        return 'Real Estate (Bất động sản)';
      case AssetType.savingsDeposit:
        return 'Savings Deposit (Tiết kiệm)';
    }
  }

  String toJson() => name;

  static AssetType fromJson(String json) {
    return AssetType.values.firstWhere(
      (e) => e.name == json,
      orElse: () => AssetType.stock,
    );
  }
}
