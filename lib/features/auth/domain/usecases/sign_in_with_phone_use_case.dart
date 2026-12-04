import '../repositories/auth_repository.dart';

class SignInWithPhoneUseCase {
  final AuthRepository repository;

  SignInWithPhoneUseCase(this.repository);

  Future<String> call(
    String phoneNumber,
    void Function(String verificationId) codeSent,
    void Function(String error) verificationFailed,
  ) {
    return repository.signInWithPhone(phoneNumber, codeSent, verificationFailed);
  }
}
