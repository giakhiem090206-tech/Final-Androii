import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class SignUpWithEmailUseCase {
  final AuthRepository repository;

  SignUpWithEmailUseCase(this.repository);

  Future<UserEntity?> call(String email, String password, {String? displayName}) {
    return repository.signUpWithEmail(email, password, displayName: displayName);
  }
}
