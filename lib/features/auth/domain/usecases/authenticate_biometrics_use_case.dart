import '../repositories/auth_repository.dart';

class AuthenticateBiometricsUseCase {
  final AuthRepository repository;

  AuthenticateBiometricsUseCase(this.repository);

  Future<bool> call() {
    return repository.authenticateWithBiometrics();
  }
}
