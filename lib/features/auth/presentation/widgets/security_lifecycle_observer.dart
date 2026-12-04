import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_providers.dart';

class SecurityLifecycleObserver extends ConsumerStatefulWidget {
  final Widget child;

  const SecurityLifecycleObserver({super.key, required this.child});

  @override
  ConsumerState<SecurityLifecycleObserver> createState() => _SecurityLifecycleObserverState();
}

class _SecurityLifecycleObserverState extends ConsumerState<SecurityLifecycleObserver> with WidgetsBindingObserver {
  bool _isObscured = false;
  static const MethodChannel _platformChannel = MethodChannel('final_app/security');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setSecureFlag(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setSecureFlag(false);
    super.dispose();
  }

  Future<void> _setSecureFlag(bool secure) async {
    try {
      await _platformChannel.invokeMethod('setSecureFlag', {'secure': secure});
    } catch (_) {
      // Platform channel might not be implemented on unsupported platforms (like web/desktop)
    }
  }

  /// Re-lock only after the app really spent time in the background. Locking on every
  /// `inactive`/`paused` forced a PIN re-entry after permission dialogs, the share sheet,
  /// the camera/gallery picker, etc.
  static const Duration _relockAfter = Duration(seconds: 30);
  DateTime? _backgroundedAt;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Privacy overlay: hide balances in the recent-apps switcher.
      setState(() => _isObscured = true);
      if (state == AppLifecycleState.paused) _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _backgroundedAt == null ? Duration.zero : DateTime.now().difference(_backgroundedAt!);
      _backgroundedAt = null;
      if (away >= _relockAfter) {
        ref.read(appLockProvider.notifier).lockApp();
      } else {
        ref.read(appLockProvider.notifier).resetInactivityTimer();
      }
      setState(() => _isObscured = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      // Any touch counts as activity, so the inactivity auto-lock never fires while the app is in use.
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => ref.read(appLockProvider.notifier).resetInactivityTimer(),
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isObscured)
          Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: const Center(
              child: Icon(Icons.lock, size: 80, color: Colors.green),
            ),
          ),
      ],
    );
  }
}
