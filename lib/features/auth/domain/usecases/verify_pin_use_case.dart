import '../repositories/auth_repository.dart';

class VerifyPinUseCase {
  final AuthRepository repository;

  VerifyPinUseCase(this.repository);

  Future<bool> call(String pin) {
    return repository.verifyPin(pin);
  }
}
