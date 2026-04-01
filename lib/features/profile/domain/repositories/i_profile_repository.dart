import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/address_profile.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';

abstract class IProfileRepository {
  Future<Either<Failure, User>> getUserProfile(String uid);

  Future<Either<Failure, Unit>> updateUserProfile(User user);

  Future<Either<Failure, Unit>> saveParentHomeAddress({
    required String parentId,
    required AddressProfile homeAddress,
  });
}
