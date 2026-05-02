import 'package:esas_mobile/core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class WatchRideStudents {
  final IRideManagementRepository repository;

  const WatchRideStudents(this.repository);

  Stream<Either<Failure, List<RideStudent>>> call(String rideId) =>
      repository.watchRideStudents(rideId);
}
