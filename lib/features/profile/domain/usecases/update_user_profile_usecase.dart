import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../repositories/i_profile_repository.dart';

class UpdateUserProfileUseCase {
  final IProfileRepository repository;

  UpdateUserProfileUseCase(this.repository);

  Future<Either<Failure, Unit>> call(User user) async {
    return await repository.updateUserProfile(user);
  }
}
