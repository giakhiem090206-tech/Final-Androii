import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/authenticate_biometrics_use_case.dart';
import '../../domain/usecases/delete_account_use_case.dart';
import '../../domain/usecases/hash_pin_use_case.dart';
import '../../domain/usecases/sign_in_with_email_use_case.dart';
import '../../domain/usecases/sign_in_with_google_use_case.dart';
import '../../domain/usecases/sign_in_with_phone_use_case.dart';
import '../../domain/usecases/sign_out_use_case.dart';
import '../../domain/usecases/sign_up_with_email_use_case.dart';
import '../../domain/usecases/verify_phone_otp_use_case.dart';
import '../../domain/usecases/verify_pin_use_case.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

final authStateChangesProvider = StreamProvider<UserEntity?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges;
});

// Overriding or providing authStateProvider for GoRouter
final authStateProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  return authState.value != null;
});

// Must be reactive: it previously read `repository.currentUser` once (often before login), cached
// null forever, and every repository then fell back to the `users/guest_user/...` path, which the
// security rules correctly reject (permission-denied). Now it rebuilds on every auth change.
final currentUserProvider = Provider<UserEntity?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  return authState.valueOrNull ?? ref.watch(authRepositoryProvider).currentUser;
});

// Use Cases Providers
final signInWithEmailUseCaseProvider = Provider((ref) => SignInWithEmailUseCase(ref.watch(authRepositoryProvider)));
final signUpWithEmailUseCaseProvider = Provider((ref) => SignUpWithEmailUseCase(ref.watch(authRepositoryProvider)));
final signInWithGoogleUseCaseProvider = Provider((ref) => SignInWithGoogleUseCase(ref.watch(authRepositoryProvider)));
final signInWithPhoneUseCaseProvider = Provider((ref) => SignInWithPhoneUseCase(ref.watch(authRepositoryProvider)));
final verifyPhoneOtpUseCaseProvider = Provider((ref) => VerifyPhoneOtpUseCase(ref.watch(authRepositoryProvider)));
final signOutUseCaseProvider = Provider((ref) => SignOutUseCase(ref.watch(authRepositoryProvider)));
final deleteAccountUseCaseProvider = Provider((ref) => DeleteAccountUseCase(ref.watch(authRepositoryProvider)));
final verifyPinUseCaseProvider = Provider((ref) => VerifyPinUseCase(ref.watch(authRepositoryProvider)));
final hashPinUseCaseProvider = Provider((ref) => HashPinUseCase());
final authenticateBiometricsUseCaseProvider = Provider((ref) => AuthenticateBiometricsUseCase(ref.watch(authRepositoryProvider)));

// Private Mode Provider (F24)
final privateModeProvider = StateProvider<bool>((ref) => false);

// App Lock State / Controller
class AppLockState {
  final bool isLocked;
  final bool hasPinSet;
  final bool isBiometricsEnabled;
  final int failedAttempts;
  final bool isLockedOut;
  final Duration? remainingLockoutTime;
  final int pinLength;

  const AppLockState({
    this.pinLength = 4,
    this.isLocked = false,
    this.hasPinSet = false,
    this.isBiometricsEnabled = false,
    this.failedAttempts = 0,
    this.isLockedOut = false,
    this.remainingLockoutTime,
  });

  AppLockState copyWith({
    bool? isLocked,
    bool? hasPinSet,
    bool? isBiometricsEnabled,
    int? failedAttempts,
    bool? isLockedOut,
    Duration? remainingLockoutTime,
    int? pinLength,
  }) {
    return AppLockState(
      pinLength: pinLength ?? this.pinLength,
      isLocked: isLocked ?? this.isLocked,
      hasPinSet: hasPinSet ?? this.hasPinSet,
      isBiometricsEnabled: isBiometricsEnabled ?? this.isBiometricsEnabled,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      isLockedOut: isLockedOut ?? this.isLockedOut,
      remainingLockoutTime: remainingLockoutTime ?? this.remainingLockoutTime,
    );
  }
}

class AppLockNotifier extends StateNotifier<AppLockState> {
  final AuthRepository _repository;
  Timer? _inactivityTimer;
  /// Auto-lock after this long without any touch (reset on every pointer event, see SecurityLifecycleObserver).
  static const Duration inactivityTimeout = Duration(minutes: 5);

  AppLockNotifier(this._repository) : super(const AppLockState()) {
    checkSecurityStatus();
  }

  Future<void> checkSecurityStatus() async {
    final hasPin = await _repository.hasPin();
    final biometricsEnabled = await _repository.isBiometricsEnabled();
    final failedAttempts = await _repository.getFailedPinAttempts();
    final lockedOut = await _repository.isLockedOut();
    final remainingTime = await _repository.getRemainingLockoutTime();
    final pinLength = await _repository.getPinLength();

    state = state.copyWith(
      pinLength: pinLength,
      hasPinSet: hasPin,
      isBiometricsEnabled: biometricsEnabled,
      failedAttempts: failedAttempts,
      isLockedOut: lockedOut,
      remainingLockoutTime: remainingTime,
      isLocked: hasPin, // Lock by default on start if PIN is set
    );
  }

  void lockApp() {
    if (state.hasPinSet) {
      state = state.copyWith(isLocked: true);
    }
  }

  void unlockApp() {
    state = state.copyWith(isLocked: false);
    resetInactivityTimer();
  }

  void resetInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(inactivityTimeout, () {
      lockApp();
    });
  }

  Future<bool> verifyPin(String pin) async {
    try {
      final success = await _repository.verifyPin(pin);
      if (success) {
        unlockApp();
        return true;
      } else {
        final attempts = await _repository.getFailedPinAttempts();
        final lockedOut = await _repository.isLockedOut();
        final remaining = await _repository.getRemainingLockoutTime();
        state = state.copyWith(
          failedAttempts: attempts,
          isLockedOut: lockedOut,
          remainingLockoutTime: remaining,
        );
        return false;
      }
    } catch (e) {
      final lockedOut = await _repository.isLockedOut();
      final remaining = await _repository.getRemainingLockoutTime();
      state = state.copyWith(
        isLockedOut: lockedOut,
        remainingLockoutTime: remaining,
      );
      return false;
    }
  }

  Future<void> setPin(String pin) async {
    await _repository.setPin(pin);
    // Keep the current (unlocked) session: the new PIN is asked for on the next lock, not right now.
    state = state.copyWith(
      hasPinSet: true,
      pinLength: pin.length,
      failedAttempts: 0,
      isLockedOut: false,
    );
    resetInactivityTimer();
  }

  /// Re-reads the lockout status; called by the lock screen when its countdown reaches zero.
  Future<void> refreshLockout() async {
    final lockedOut = await _repository.isLockedOut();
    final attempts = await _repository.getFailedPinAttempts();
    state = state.copyWith(isLockedOut: lockedOut, failedAttempts: attempts);
  }

  /// "Forgot PIN": remove the PIN and sign out, so the user proves identity with their account again.
  Future<void> forgotPin() async {
    await _repository.clearPin();
    await _repository.signOut();
    state = state.copyWith(hasPinSet: false, isLocked: false, isLockedOut: false, failedAttempts: 0);
  }

  Future<bool> authenticateBiometrics() async {
    final success = await _repository.authenticateWithBiometrics();
    if (success) {
      unlockApp();
    }
    return success;
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    await _repository.setBiometricsEnabled(enabled);
    state = state.copyWith(isBiometricsEnabled: enabled);
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    super.dispose();
  }
}

final appLockProvider = StateNotifierProvider<AppLockNotifier, AppLockState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return AppLockNotifier(repo);
});
