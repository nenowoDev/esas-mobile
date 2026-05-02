import 'package:esas_mobile/core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class WatchActiveRide {
  final IRideManagementRepository repository;

  const WatchActiveRide(this.repository);

  Stream<Either<Failure, Ride>> call(String rideId) =>
      repository.watchActiveRide(rideId);
}
