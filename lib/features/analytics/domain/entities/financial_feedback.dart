enum FeedbackSeverity {
  info,
  warning,
  danger,
  success,
}

class FinancialFeedback {
  final String id;
  final String title;
  final String observation;
  final String actionableAdvice;
  final FeedbackSeverity severity;

  const FinancialFeedback({
    required this.id,
    required this.title,
    required this.observation,
    required this.actionableAdvice,
    required this.severity,
  });
}
