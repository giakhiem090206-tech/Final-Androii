import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_providers.dart';

class AppLockScreen extends ConsumerStatefulWidget {
  final Widget child;

  const AppLockScreen({super.key, required this.child});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _enteredPin = '';
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _countdown;
  int _secondsLeft = 0;
  bool _confirmingForgotPin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBiometricsOnStart();
      final state = ref.read(appLockProvider);
      if (state.isLockedOut) _startCountdown(state.remainingLockoutTime);
    });
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  /// Live countdown while the keypad is blocked after 5 wrong PINs.
  void _startCountdown(Duration? remaining) {
    _countdown?.cancel();
    setState(() => _secondsLeft = (remaining?.inSeconds ?? 30).clamp(1, 30));
    _countdown = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) return t.cancel();
      if (_secondsLeft <= 1) {
        t.cancel();
        await ref.read(appLockProvider.notifier).refreshLockout();
        if (mounted) {
          setState(() {
            _secondsLeft = 0;
            _errorMessage = null;
          });
        }
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _executeForgotPin() async {
    _countdown?.cancel();
    setState(() => _confirmingForgotPin = false);
    await ref.read(appLockProvider.notifier).forgotPin();
  }

  Future<void> _checkBiometricsOnStart() async {
    final lockState = ref.read(appLockProvider);
    if (lockState.isBiometricsEnabled && lockState.isLocked) {
      await ref.read(appLockProvider.notifier).authenticateBiometrics();
    }
  }

  void _onNumberPressed(String number) {
    if (_secondsLeft > 0 || _isLoading) return; // keypad blocked during lockout
    final pinLength = ref.read(appLockProvider).pinLength;
    if (_enteredPin.length < pinLength) {
      setState(() {
        _enteredPin += number;
        _errorMessage = null;
      });
      if (_enteredPin.length == pinLength) {
        _verifyPin();
      }
    }
  }

  void _onDeletePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _errorMessage = null;
      });
    }
  }

  Future<void> _verifyPin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final success = await ref.read(appLockProvider.notifier).verifyPin(_enteredPin);
    if (!success) {
      setState(() {
        _enteredPin = '';
        _isLoading = false;
        final state = ref.read(appLockProvider);
        if (state.isLockedOut) {
          _errorMessage = null; // the countdown text below replaces it
          _startCountdown(state.remainingLockoutTime);
        } else {
          final left = 5 - state.failedAttempts;
          _errorMessage = 'Incorrect PIN ($left attempt${left == 1 ? '' : 's'} remaining)';
        }
      });
    } else {
      setState(() {
        _isLoading = false;
        _enteredPin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(appLockProvider);

    if (!lockState.isLocked) {
      return widget.child;
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: Colors.green),
              const SizedBox(height: 16),
              Text(
                'Enter Security PIN',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Protecting your financial data',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(lockState.pinLength, (index) {
                  final isFilled = index < _enteredPin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isFilled ? Colors.green : Colors.grey.withOpacity(0.3),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              if (_secondsLeft > 0) ...[
                Text(
                  'Too many failed attempts.\nTry again in $_secondsLeft s',
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],
              if (_errorMessage != null) ...[
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],
              if (_isLoading) ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
              ],
              const Spacer(),
              // Keypad
              for (var row in [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
                ['bio', '0', 'del']
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: row.map((key) {
                      if (key == 'bio') {
                        return IconButton(
                          onPressed: lockState.isBiometricsEnabled
                              ? () => ref.read(appLockProvider.notifier).authenticateBiometrics()
                              : null,
                          icon: const Icon(Icons.fingerprint, size: 32),
                        );
                      } else if (key == 'del') {
                        return IconButton(
                          onPressed: _onDeletePressed,
                          icon: const Icon(Icons.backspace_outlined, size: 28),
                        );
                      } else {
                        return InkWell(
                          onTap: () => _onNumberPressed(key),
                          borderRadius: BorderRadius.circular(32),
                          child: Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.withOpacity(0.1),
                            ),
                            child: Text(
                              key,
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w500),
                            ),
                          ),
                        );
                      }
                    }).toList(),
                  ),
                ),
              if (_confirmingForgotPin)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Reset PIN & sign out? '),
                    TextButton(
                      onPressed: () => setState(() => _confirmingForgotPin = false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: _executeForgotPin,
                      child: const Text('Sign out'),
                    ),
                  ],
                )
              else
                TextButton(
                  onPressed: () => setState(() => _confirmingForgotPin = true),
                  child: const Text('Forgot PIN?'),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
