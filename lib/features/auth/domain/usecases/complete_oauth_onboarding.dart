import 'package:fpdart/fpdart.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/auth_repository.dart';

class CompleteOAuthOnboarding {
  final AuthRepository repository;
  const CompleteOAuthOnboarding(this.repository);

  Future<Either<Failure, User>> call({
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  }) async {
    return repository.completeOAuthOnboarding(
      displayName: displayName,
      phone: phone,
      role: role,
      guardianRole: guardianRole,
      vehicleInfo: vehicleInfo,
    );
  }
}
