import 'package:flutter_test/flutter_test.dart';
import 'package:final_app/features/auth/domain/usecases/hash_pin_use_case.dart';

void main() {
  group('Auth & Security Unit Tests', () {
    test('HashPinUseCase generates unique non-empty salts', () {
      final hashUseCase = HashPinUseCase();
      final salt1 = hashUseCase.generateSalt();
      final salt2 = hashUseCase.generateSalt();

      expect(salt1.isNotEmpty, true);
      expect(salt2.isNotEmpty, true);
      expect(salt1 != salt2, true);
    });

    test('HashPinUseCase produces deterministic hashed output for same PIN and salt', () {
      final hashUseCase = HashPinUseCase();
      const pin = '1234';
      const salt = 'test_salt_123';

      final hash1 = hashUseCase(pin, salt);
      final hash2 = hashUseCase(pin, salt);

      expect(hash1, hash2);
      expect(hash1.length, 64); // SHA-256 hex length
    });

    test('HashPinUseCase produces different hashes for different PINs with same salt', () {
      final hashUseCase = HashPinUseCase();
      const salt = 'test_salt_123';

      final hash1 = hashUseCase('1234', salt);
      final hash2 = hashUseCase('5678', salt);

      expect(hash1 != hash2, true);
    });
  });
}
