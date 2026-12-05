import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/hash_pin_use_case.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final fb.FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;
  final FirebaseFirestore _firestore;
  final HashPinUseCase _hashPinUseCase;

  static const String _keyPinHash = 'secure_pin_hash';
  static const String _keyPinSalt = 'secure_pin_salt';
  static const String _keyBiometricsEnabled = 'biometrics_enabled';
  static const String _keyFailedPinAttempts = 'failed_pin_attempts';
  static const String _keyLockoutUntil = 'lockout_until';
  static const String _keyPinLength = 'secure_pin_length';
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(seconds: 30);

  AuthRepositoryImpl({
    fb.FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
    FirebaseFirestore? firestore,
    HashPinUseCase? hashPinUseCase,
  })  : _firebaseAuth = firebaseAuth ?? fb.FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication(),
        _firestore = firestore ?? FirebaseFirestore.instance,
        _hashPinUseCase = hashPinUseCase ?? HashPinUseCase();

  @override
  UserEntity? get currentUser {
    final user = _firebaseAuth.currentUser;
    return user != null ? UserModel.fromFirebaseUser(user) : null;
  }

  @override
  Stream<UserEntity?> get authStateChanges {
    return _firebaseAuth.authStateChanges().map(
          (user) => user != null ? UserModel.fromFirebaseUser(user) : null,
        );
  }

  @override
  Future<UserEntity?> signInWithEmail(String email, String password) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (credential.user != null) {
      await _syncUserDocument(credential.user!);
      return UserModel.fromFirebaseUser(credential.user!);
    }
    return null;
  }

  @override
  Future<UserEntity?> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }
      await _syncUserDocument(user);
      return UserModel.fromFirebaseUser(user);
    }
    return null;
  }

  @override
  Future<UserEntity?> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final googleAuth = await googleUser.authentication;
    final credential = fb.GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user != null) {
      await _syncUserDocument(user);
      return UserModel.fromFirebaseUser(user);
    }
    return null;
  }

  @override
  Future<String> signInWithPhone(
    String phoneNumber,
    void Function(String verificationId) codeSent,
    void Function(String error) verificationFailed,
  ) async {
    String generatedVerificationId = '';
    await _firebaseAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (fb.PhoneAuthCredential credential) async {
        await _firebaseAuth.signInWithCredential(credential);
        if (_firebaseAuth.currentUser != null) {
          await _syncUserDocument(_firebaseAuth.currentUser!);
        }
      },
      verificationFailed: (fb.FirebaseAuthException e) {
        verificationFailed(e.message ?? 'Phone verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        generatedVerificationId = verificationId;
        codeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
    return generatedVerificationId;
  }

  @override
  Future<UserEntity?> verifyPhoneOtp(String verificationId, String smsCode) async {
    final credential = fb.PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user != null) {
      await _syncUserDocument(user);
      return UserModel.fromFirebaseUser(user);
    }
    return null;
  }

  @override
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _firebaseAuth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      final uid = user.uid;
      // Delete user data from Firestore first or via Cloud Function / batch delete
      await _firestore.collection('users').doc(uid).delete();
      await user.delete();
      await signOut();
    }
  }

  @override
  Future<bool> hasPin() async {
    final pinHash = await _secureStorage.read(key: _keyPinHash);
    return pinHash != null && pinHash.isNotEmpty;
  }

  @override
  Future<void> setPin(String pin) async {
    final salt = _hashPinUseCase.generateSalt();
    final hash = _hashPinUseCase(pin, salt);
    await _secureStorage.write(key: _keyPinSalt, value: salt);
    await _secureStorage.write(key: _keyPinHash, value: hash);
    await _secureStorage.write(key: _keyPinLength, value: pin.length.toString());
    // Reset failed attempts on new PIN set
    await _secureStorage.write(key: _keyFailedPinAttempts, value: '0');
    await _secureStorage.delete(key: _keyLockoutUntil);
  }

  @override
  Future<int> getPinLength() async {
    final stored = int.tryParse(await _secureStorage.read(key: _keyPinLength) ?? '');
    return stored == 6 ? 6 : 4;
  }

  @override
  Future<void> clearPin() async {
    await _secureStorage.delete(key: _keyPinHash);
    await _secureStorage.delete(key: _keyPinSalt);
    await _secureStorage.delete(key: _keyPinLength);
    await _secureStorage.write(key: _keyFailedPinAttempts, value: '0');
    await _secureStorage.delete(key: _keyLockoutUntil);
  }

  @override
  Future<bool> verifyPin(String pin) async {
    if (await isLockedOut()) {
      throw Exception('Too many failed attempts. Account temporarily locked.');
    }

    final storedSalt = await _secureStorage.read(key: _keyPinSalt);
    final storedHash = await _secureStorage.read(key: _keyPinHash);

    if (storedSalt == null || storedHash == null) {
      return false;
    }

    final inputHash = _hashPinUseCase(pin, storedSalt);
    if (inputHash == storedHash) {
      // Reset failed attempts
      await _secureStorage.write(key: _keyFailedPinAttempts, value: '0');
      await _secureStorage.delete(key: _keyLockoutUntil);
      return true;
    } else {
      await _incrementFailedAttempts();
      return false;
    }
  }

  @override
  Future<int> getFailedPinAttempts() async {
    final attempts = await _secureStorage.read(key: _keyFailedPinAttempts);
    return int.tryParse(attempts ?? '0') ?? 0;
  }

  @override
  Future<bool> isLockedOut() async {
    final lockoutUntilStr = await _secureStorage.read(key: _keyLockoutUntil);
    if (lockoutUntilStr == null) return false;

    final lockoutUntil = DateTime.tryParse(lockoutUntilStr);
    if (lockoutUntil == null) return false;

    if (DateTime.now().isBefore(lockoutUntil)) {
      return true;
    } else {
      // Lockout expired, reset lockout timestamp
      await _secureStorage.delete(key: _keyLockoutUntil);
      await _secureStorage.write(key: _keyFailedPinAttempts, value: '0');
      return false;
    }
  }

  @override
  Future<Duration?> getRemainingLockoutTime() async {
    final lockoutUntilStr = await _secureStorage.read(key: _keyLockoutUntil);
    if (lockoutUntilStr == null) return null;

    final lockoutUntil = DateTime.tryParse(lockoutUntilStr);
    if (lockoutUntil == null) return null;

    final difference = lockoutUntil.difference(DateTime.now());
    if (difference.isNegative) {
      return null;
    }
    return difference;
  }

  @override
  Future<bool> authenticateWithBiometrics() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!isAvailable) return false;

      return await _localAuth.authenticate(
        localizedReason: 'Authenticate to access Final APP',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (e) {
      return false;
    }
  }

  @override
  Future<bool> isBiometricsEnabled() async {
    final val = await _secureStorage.read(key: _keyBiometricsEnabled);
    return val == 'true';
  }

  @override
  Future<void> setBiometricsEnabled(bool enabled) async {
    await _secureStorage.write(key: _keyBiometricsEnabled, value: enabled.toString());
  }

  Future<void> _incrementFailedAttempts() async {
    int attempts = await getFailedPinAttempts();
    attempts++;
    await _secureStorage.write(key: _keyFailedPinAttempts, value: attempts.toString());

    if (attempts >= _maxFailedAttempts) {
      final lockoutUntil = DateTime.now().add(_lockoutDuration);
      // 5 wrong PINs: block further attempts for 30 s. We do NOT sign out here – the lock screen
      // shows a live countdown and the correct PIN works again afterwards. Users who really forgot
      // the PIN use "Forgot PIN", which clears it and asks them to sign in again.
      await _secureStorage.write(key: _keyLockoutUntil, value: lockoutUntil.toIso8601String());
    }
  }

  Future<void> _syncUserDocument(fb.User user) async {
    final userDocRef = _firestore.collection('users').doc(user.uid);
    final docSnapshot = await userDocRef.get();
    if (!docSnapshot.exists) {
      await userDocRef.set({
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'phoneNumber': user.phoneNumber,
        'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
