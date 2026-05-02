import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class StartRideParams extends Equatable {
  final String rideId;
  final String driverId;
  final List<RideStudent> acceptedStudents;
  final double driverLat;
  final double driverLng;

  const StartRideParams({
    required this.rideId,
    required this.driverId,
    required this.acceptedStudents,
    required this.driverLat,
    required this.driverLng,
  });

  @override
  List<Object?> get props =>
      [rideId, driverId, acceptedStudents, driverLat, driverLng];
}

class StartRide {
  final IRideManagementRepository repository;

  const StartRide(this.repository);

  Future<Either<Failure, Unit>> call(StartRideParams params) =>
      repository.startRide(
        rideId: params.rideId,
        driverId: params.driverId,
        acceptedStudents: params.acceptedStudents,
        driverLat: params.driverLat,
        driverLng: params.driverLng,
      );
}
