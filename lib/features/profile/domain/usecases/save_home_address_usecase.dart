import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/address_profile.dart';
import '../repositories/i_profile_repository.dart';

class SaveHomeAddressUseCase {
  final IProfileRepository repository;

  SaveHomeAddressUseCase(this.repository);

  Future<Either<Failure, Unit>> call({
    required String parentId,
    required AddressProfile homeAddress,
  }) async {
    return await repository.saveParentHomeAddress(
      parentId: parentId,
      homeAddress: homeAddress,
    );
  }
}
