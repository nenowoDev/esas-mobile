import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/auth_repository.dart';

class SendPasswordResetEmail {
  final AuthRepository repository;
  const SendPasswordResetEmail(this.repository);

  Future<Either<Failure, Unit>> call({required String email}) async {
    return repository.sendPasswordResetEmail(email: email);
  }
}
