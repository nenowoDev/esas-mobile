import 'package:fpdart/fpdart.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../../../core/errors/failure.dart';

abstract class AuthRepository {
  Stream<User?> watchCurrentUser();

  Future<Either<Failure, User>> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  });

  Future<Either<Failure, User>> loginWithEmail({
    required String email,
    required String password,
  });

  Future<Either<Failure, User>> signInWithGoogle();

  Future<Either<Failure, User>> completeOAuthOnboarding({
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  });

  Future<Either<Failure, Unit>> sendPasswordResetEmail({required String email});

  Future<Either<Failure, Unit>> logout();
}
