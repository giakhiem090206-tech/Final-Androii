import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity?> signInWithEmail(String email, String password);
  Future<UserEntity?> signUpWithEmail(String email, String password, {String? displayName});
  Future<UserEntity?> signInWithGoogle();
  Future<String> signInWithPhone(
    String phoneNumber,
    void Function(String verificationId) codeSent,
    void Function(String error) verificationFailed,
  );
  Future<UserEntity?> verifyPhoneOtp(String verificationId, String smsCode);
  Future<void> signOut();
  Future<void> deleteAccount();
  Future<bool> verifyPin(String pin);
  Future<void> setPin(String pin);
  Future<bool> hasPin();
  Future<bool> authenticateWithBiometrics();
  Future<bool> isBiometricsEnabled();
  Future<void> setBiometricsEnabled(bool enabled);
  Future<int> getFailedPinAttempts();
  Future<bool> isLockedOut();
  Future<Duration?> getRemainingLockoutTime();
  Stream<UserEntity?> get authStateChanges;
  UserEntity? get currentUser;
}
