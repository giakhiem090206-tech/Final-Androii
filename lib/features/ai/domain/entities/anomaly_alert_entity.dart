enum AnomalyType {
  robustZScore,
  newMerchant,
  velocitySpike,
}

class AnomalyAlertEntity {
  final String id;
  final String transactionId;
  final String categoryId;
  final String categoryName;
  final String title;
  final double amount;
  final String currency;
  final DateTime date;
  final AnomalyType type;
  final String explanation;
  final double severityRatio;

  const AnomalyAlertEntity({
    required this.id,
    required this.transactionId,
    required this.categoryId,
    required this.categoryName,
    required this.title,
    required this.amount,
    this.currency = 'VND',
    required this.date,
    required this.type,
    required this.explanation,
    required this.severityRatio,
  });
}
