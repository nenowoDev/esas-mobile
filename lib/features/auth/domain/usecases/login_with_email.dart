import 'package:fpdart/fpdart.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/auth_repository.dart';

class LoginWithEmail {
  final AuthRepository repository;
  const LoginWithEmail(this.repository);

  Future<Either<Failure, User>> call({
    required String email,
    required String password,
  }) async {
    return repository.loginWithEmail(email: email, password: password);
  }
}
