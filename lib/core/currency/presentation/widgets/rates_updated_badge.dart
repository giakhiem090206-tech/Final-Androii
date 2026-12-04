import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/currency_providers.dart';

class RatesUpdatedBadge extends ConsumerWidget {
  const RatesUpdatedBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastUpdated = ref.watch(ratesLastUpdatedProvider);

    if (lastUpdated == null) {
      return const Chip(
        avatar: Icon(Icons.warning_amber, size: 16, color: Colors.orange),
        label: Text('Rates offline / fallback', style: TextStyle(fontSize: 12)),
        visualDensity: VisualDensity.compact,
      );
    }

    final difference = DateTime.now().difference(lastUpdated);
    String timeAgo;
    if (difference.inMinutes < 1) {
      timeAgo = 'Just now';
    } else if (difference.inHours < 1) {
      timeAgo = '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      timeAgo = '${difference.inHours}h ago';
    } else {
      timeAgo = '${difference.inDays}d ago';
    }

    return Tooltip(
      message: 'Exchange rates updated at ${lastUpdated.toLocal()}',
      child: Chip(
        avatar: const Icon(Icons.sync, size: 16, color: Colors.green),
        label: Text('Rates updated $timeAgo', style: const TextStyle(fontSize: 12)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
