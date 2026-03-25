import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_remote_data_source.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource remoteDataSource;

  DashboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, bool>> toggleDriverAvailability({
    required bool isAvailable,
  }) async {
    try {
      final result = await remoteDataSource.setAvailabilityStatus(
        isAvailable: isAvailable,
      );
      return Either.right(result);
    } on FirebaseAuthException catch (e) {
      return Either.left(
        AuthFailure(e.message ?? 'Authentication configuration failure.'),
      );
    } catch (e) {
      return Either.left(
        ServerFailure('Firestore transactional write exception: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> cleanupEmptyActiveRide({
    required String rideId,
  }) async {
    try {
      await remoteDataSource.deleteEmptyRideContainer(rideId: rideId);
      return Either.right(null);
    } catch (e) {
      return Either.left(
        ServerFailure('Failed to cleanly dissolve empty ride container: $e'),
      );
    }
  }
}
