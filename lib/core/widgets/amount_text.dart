import 'package:flutter/material.dart';
import '../utils/currency_formatter.dart';

class AmountText extends StatelessWidget {
  final num amount;
  final String currencyCode;
  final TextStyle? style;
  final bool isIncome;

  const AmountText({
    super.key,
    required this.amount,
    this.currencyCode = 'VND',
    this.style,
    this.isIncome = false,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = CurrencyFormatter.format(amount, currencyCode: currencyCode);
    final prefix = isIncome && amount > 0 ? '+' : '';
    final color = isIncome ? Colors.green : (amount < 0 ? Colors.red : null);

    return Text(
      '$prefix$formatted',
      style: style?.copyWith(color: color) ?? TextStyle(color: color, fontWeight: FontWeight.bold),
    );
  }
}
