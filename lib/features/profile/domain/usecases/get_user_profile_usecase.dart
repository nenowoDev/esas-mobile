import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../repositories/i_profile_repository.dart';

class GetUserProfileUseCase {
  final IProfileRepository repository;

  GetUserProfileUseCase(this.repository);

  Future<Either<Failure, User>> call(String uid) async {
    return await repository.getUserProfile(uid);
  }
}
