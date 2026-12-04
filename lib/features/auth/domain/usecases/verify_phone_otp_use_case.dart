import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class VerifyPhoneOtpUseCase {
  final AuthRepository repository;

  VerifyPhoneOtpUseCase(this.repository);

  Future<UserEntity?> call(String verificationId, String smsCode) {
    return repository.verifyPhoneOtp(verificationId, smsCode);
  }
}
