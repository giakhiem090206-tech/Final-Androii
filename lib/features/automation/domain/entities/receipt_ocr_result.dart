class ReceiptOcrResult {
  final String merchantName;
  final double totalAmount;
  final DateTime? date;
  final String rawText;
  final String? suggestedCategory;
  final double confidenceScore;
  final String? receiptImageUrl;

  const ReceiptOcrResult({
    required this.merchantName,
    required this.totalAmount,
    this.date,
    required this.rawText,
    this.suggestedCategory,
    required this.confidenceScore,
    this.receiptImageUrl,
  });

  ReceiptOcrResult copyWith({
    String? merchantName,
    double? totalAmount,
    DateTime? date,
    String? rawText,
    String? suggestedCategory,
    double? confidenceScore,
    String? receiptImageUrl,
  }) {
    return ReceiptOcrResult(
      merchantName: merchantName ?? this.merchantName,
      totalAmount: totalAmount ?? this.totalAmount,
      date: date ?? this.date,
      rawText: rawText ?? this.rawText,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      receiptImageUrl: receiptImageUrl ?? this.receiptImageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'merchantName': merchantName,
        'totalAmount': totalAmount,
        'date': date?.toIso8601String(),
        'rawText': rawText,
        'suggestedCategory': suggestedCategory,
        'confidenceScore': confidenceScore,
        'receiptImageUrl': receiptImageUrl,
      };

  factory ReceiptOcrResult.fromJson(Map<String, dynamic> json) => ReceiptOcrResult(
        merchantName: json['merchantName'] as String? ?? 'Unknown Merchant',
        totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
        date: json['date'] != null ? DateTime.tryParse(json['date'] as String) : null,
        rawText: json['rawText'] as String? ?? '',
        suggestedCategory: json['suggestedCategory'] as String?,
        confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.0,
        receiptImageUrl: json['receiptImageUrl'] as String?,
      );
}
