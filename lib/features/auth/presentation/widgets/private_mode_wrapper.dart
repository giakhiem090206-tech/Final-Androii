import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_providers.dart';

class PrivateModeWrapper extends ConsumerWidget {
  final Widget child;
  final String maskedText;

  const PrivateModeWrapper({
    super.key,
    required this.child,
    this.maskedText = '••••••',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPrivateMode = ref.watch(privateModeProvider);

    if (isPrivateMode) {
      return Tooltip(
        message: 'Private Mode Active (Tap to reveal)',
        child: InkWell(
          onTap: () {
            ref.read(privateModeProvider.notifier).state = false;
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              maskedText,
              style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
          ),
        ),
      );
    }

    return child;
  }
}
