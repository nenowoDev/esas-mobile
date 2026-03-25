import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/dashboard_repository.dart';

class CleanupEmptyActiveRide {
  final DashboardRepository repository;

  const CleanupEmptyActiveRide(this.repository);

  Future<Either<Failure, void>> call({required String rideId}) async {
    return repository.cleanupEmptyActiveRide(rideId: rideId);
  }
}
