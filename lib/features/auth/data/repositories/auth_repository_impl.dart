import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  @override
  Stream<User?> watchCurrentUser() {
    return remoteDataSource.watchCurrentUser();
  }

  @override
  Future<Either<Failure, User>> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final userModel = await remoteDataSource.loginWithEmail(email, password);
      return Either.right(userModel);
    } on fb_auth.FirebaseAuthException catch (e) {
      return Either.left(
        AuthFailure(e.message ?? 'Authentication credentials rejected.'),
      );
    } catch (e) {
      return Either.left(
        ServerFailure('An unexpected runtime server error occurred: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, User>> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  }) async {
    try {
      if (role == UserRole.driver && vehicleInfo == null) {
        return Either.left(
          const ValidationFailure(
            'Driver profiles require valid vehicle specs info.',
          ),
        );
      }
      if (role == UserRole.guardian && guardianRole == null) {
        return Either.left(
          const ValidationFailure(
            'Guardian registration requires specifying your system profile role type.',
          ),
        );
      }

      final userModel = await remoteDataSource.registerWithEmail(
        email: email,
        password: password,
        displayName: displayName,
        phone: phone,
        role: role,
        guardianRole: guardianRole,
        vehicleInfo: vehicleInfo,
      );
      return Either.right(userModel);
    } on fb_auth.FirebaseAuthException catch (e) {
      return Either.left(
        AuthFailure(e.message ?? 'Registration submission rejected.'),
      );
    } catch (e) {
      return Either.left(ServerFailure('Failed writing profile records: $e'));
    }
  }

  @override
  Future<Either<Failure, User>> signInWithGoogle() async {
    try {
      final userModel = await remoteDataSource.signInWithGoogle();
      return Either.right(userModel);
    } on fb_auth.FirebaseAuthException catch (e) {
      return Either.left(
        AuthFailure(e.message ?? 'Google Sign-In sequence aborted.'),
      );
    } catch (e) {
      return Either.left(
        ServerFailure('External OAuth registration handshake failed: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, User>> completeOAuthOnboarding({
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  }) async {
    try {
      if (role == UserRole.driver && vehicleInfo == null) {
        return Either.left(
          const ValidationFailure(
            'Missing compulsory vehicle requirements properties setup specs.',
          ),
        );
      }

      final currentFbUser = fb_auth.FirebaseAuth.instance.currentUser;
      if (currentFbUser == null) {
        return Either.left(
          const AuthFailure(
            'Expired registration authentication token runtime session context state error.',
          ),
        );
      }

      final userModel = await remoteDataSource.completeOAuthOnboarding(
        uid: currentFbUser.uid,
        email: currentFbUser.email ?? '',
        displayName: displayName,
        phone: phone,
        role: role,
        guardianRole: guardianRole,
        vehicleInfo: vehicleInfo,
      );
      return Either.right(userModel);
    } catch (e) {
      return Either.left(
        ServerFailure('Onboarding write execution database failure: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, Unit>> sendPasswordResetEmail({
    required String email,
  }) async {
    try {
      await remoteDataSource.sendPasswordResetEmail(email);
      return Either.right(
        unit,
      );
    } on fb_auth.FirebaseAuthException catch (e) {
      return Either.left(
        AuthFailure(
          e.message ?? 'Reset password delivery link request failed.',
        ),
      );
    } catch (e) {
      return Either.left(ServerFailure('Connection error: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await remoteDataSource.logout();
      return Either.right(unit);
    } catch (e) {
      return Either.left(
        ServerFailure('Graceful session clearance operations dropped: $e'),
      );
    }
  }
}
