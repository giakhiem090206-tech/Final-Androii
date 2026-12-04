import 'asset_type.dart';

class InvestmentLotEntity {
  final String id;
  final DateTime buyDate;
  final double quantity;
  final double costBasisPerUnit; // price per unit at purchase
  final double fees;

  const InvestmentLotEntity({
    required this.id,
    required this.buyDate,
    required this.quantity,
    required this.costBasisPerUnit,
    this.fees = 0.0,
  });

  double get totalCost => (quantity * costBasisPerUnit) + fees;

  Map<String, dynamic> toJson() => {
        'id': id,
        'buyDate': buyDate.toIso8601String(),
        'quantity': quantity,
        'costBasisPerUnit': costBasisPerUnit,
        'fees': fees,
      };

  factory InvestmentLotEntity.fromJson(Map<String, dynamic> json) {
    return InvestmentLotEntity(
      id: json['id'] as String,
      buyDate: DateTime.parse(json['buyDate'] as String),
      quantity: (json['quantity'] as num).toDouble(),
      costBasisPerUnit: (json['costBasisPerUnit'] as num).toDouble(),
      fees: (json['fees'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class InvestmentEntity {
  final String id;
  final String name;
  final String symbol; // e.g. "BTC", "VCB", "SJC", "VINHOMES", "T_SAVINGS"
  final AssetType type;
  final List<InvestmentLotEntity> lots;
  final double currentPrice; // Current market price per unit
  final String? notes;
  final DateTime lastUpdated;

  const InvestmentEntity({
    required this.id,
    required this.name,
    required this.symbol,
    required this.type,
    required this.lots,
    required this.currentPrice,
    this.notes,
    required this.lastUpdated,
  });

  double get totalQuantity {
    return lots.fold(0.0, (sum, lot) => sum + lot.quantity);
  }

  double get totalCostBasis {
    return lots.fold(0.0, (sum, lot) => sum + lot.totalCost);
  }

  double get marketValue {
    return totalQuantity * currentPrice;
  }

  double get profitLoss {
    return marketValue - totalCostBasis;
  }

  double get profitLossPercentage {
    if (totalCostBasis == 0) return 0.0;
    return (profitLoss / totalCostBasis) * 100;
  }

  InvestmentEntity copyWith({
    String? id,
    String? name,
    String? symbol,
    AssetType? type,
    List<InvestmentLotEntity>? lots,
    double? currentPrice,
    String? notes,
    DateTime? lastUpdated,
  }) {
    return InvestmentEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      symbol: symbol ?? this.symbol,
      type: type ?? this.type,
      lots: lots ?? this.lots,
      currentPrice: currentPrice ?? this.currentPrice,
      notes: notes ?? this.notes,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'symbol': symbol,
        'type': type.toJson(),
        'lots': lots.map((l) => l.toJson()).toList(),
        'currentPrice': currentPrice,
        'notes': notes,
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory InvestmentEntity.fromJson(Map<String, dynamic> json) {
    return InvestmentEntity(
      id: json['id'] as String,
      name: json['name'] as String,
      symbol: json['symbol'] as String,
      type: AssetType.fromJson(json['type'] as String),
      lots: (json['lots'] as List<dynamic>)
          .map((l) => InvestmentLotEntity.fromJson(l as Map<String, dynamic>))
          .toList(),
      currentPrice: (json['currentPrice'] as num).toDouble(),
      notes: json['notes'] as String?,
      lastUpdated: DateTime.parse(json['lastUpdated'] as String),
    );
  }
}
