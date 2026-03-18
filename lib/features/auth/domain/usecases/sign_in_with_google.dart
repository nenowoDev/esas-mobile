import 'package:fpdart/fpdart.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/auth_repository.dart';

class SignInWithGoogle {
  final AuthRepository repository;
  const SignInWithGoogle(this.repository);

  Future<Either<Failure, User>> call() async {
    return repository.signInWithGoogle();
  }
}
