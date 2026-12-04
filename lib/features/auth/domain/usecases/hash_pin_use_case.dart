import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class HashPinUseCase {
  /// Generates a cryptographic random salt
  String generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Hashes a PIN with the given salt using SHA-256
  String call(String pin, String salt) {
    final bytes = utf8.encode(pin + salt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}
