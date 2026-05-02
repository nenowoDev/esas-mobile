import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class CompleteRideParams extends Equatable {
  final String rideId;
  final String driverId;

  const CompleteRideParams({required this.rideId, required this.driverId});

  @override
  List<Object?> get props => [rideId, driverId];
}

class CompleteRide {
  final IRideManagementRepository repository;

  const CompleteRide(this.repository);

  Future<Either<Failure, Unit>> call(CompleteRideParams params) =>
      repository.completeRide(
        rideId: params.rideId,
        driverId: params.driverId,
      );
}
