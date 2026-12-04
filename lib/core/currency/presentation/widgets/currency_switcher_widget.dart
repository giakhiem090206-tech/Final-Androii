import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/currency_model.dart';
import '../providers/currency_providers.dart';

class CurrencySwitcherWidget extends ConsumerWidget {
  const CurrencySwitcherWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayCurrency = ref.watch(displayCurrencyProvider);

    return DropdownButton<String>(
      value: displayCurrency,
      underline: const SizedBox(),
      icon: const Icon(Icons.swap_horiz, size: 20),
      items: Currency.supportedCurrencies.map((currency) {
        return DropdownMenuItem(
          value: currency.code,
          child: Text('${currency.code} (${currency.symbol})'),
        );
      }).toList(),
      onChanged: (code) {
        if (code != null) {
          ref.read(displayCurrencyProvider.notifier).setDisplayCurrency(code);
        }
      },
    );
  }
}
