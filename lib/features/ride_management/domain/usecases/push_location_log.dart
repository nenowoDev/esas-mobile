import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class PushLocationLogParams extends Equatable {
  final String rideId;
  final double lat;
  final double lng;
  final double heading;
  final double speed;

  const PushLocationLogParams({
    required this.rideId,
    required this.lat,
    required this.lng,
    required this.heading,
    required this.speed,
  });

  @override
  List<Object?> get props => [rideId, lat, lng, heading, speed];
}

class PushLocationLog {
  final IRideManagementRepository repository;

  const PushLocationLog(this.repository);

  Future<Either<Failure, Unit>> call(PushLocationLogParams params) =>
      repository.pushLocationLog(
        rideId: params.rideId,
        lat: params.lat,
        lng: params.lng,
        heading: params.heading,
        speed: params.speed,
      );
}
