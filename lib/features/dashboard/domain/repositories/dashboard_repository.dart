import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';

abstract class DashboardRepository {
  Future<Either<Failure, bool>> toggleDriverAvailability({required bool isAvailable});

  Future<Either<Failure, void>> cleanupEmptyActiveRide({required String rideId});
}
