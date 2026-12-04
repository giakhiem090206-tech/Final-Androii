class SpendingPredictionEntity {
  final String categoryId;
  final String categoryName;
  final double predictedAmount;
  final double confidenceLower;
  final double confidenceUpper;
  final double weightedMovingAverage;
  final double trendSlope;
  final double recurringBillsAmount;
  final double mape;
  final String currency;

  const SpendingPredictionEntity({
    required this.categoryId,
    required this.categoryName,
    required this.predictedAmount,
    required this.confidenceLower,
    required this.confidenceUpper,
    required this.weightedMovingAverage,
    required this.trendSlope,
    required this.recurringBillsAmount,
    required this.mape,
    this.currency = 'VND',
  });
}
