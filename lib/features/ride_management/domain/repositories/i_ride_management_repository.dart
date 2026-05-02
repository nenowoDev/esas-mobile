import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../shared/domain/entities/ride.dart';

abstract class IRideManagementRepository {

  Stream<Either<Failure, Ride>> watchActiveRide(String rideId);
  Stream<Either<Failure, List<RideStudent>>> watchRideStudents(String rideId);

  Future<Either<Failure, Unit>> acceptRideStudent({
    required String rideId,
    required String studentId,
    required int currentPassengerCount,
    required int seatCapacity,
  });

  Future<Either<Failure, Unit>> rejectRideStudent({
    required String rideId,
    required String studentId,
  });

  Future<Either<Failure, Unit>> startRide({
    required String rideId,
    required String driverId,
    required List<RideStudent> acceptedStudents,
    required double driverLat,
    required double driverLng,
  });

  Future<Either<Failure, StreamUrls>> requestStreamUrls({
    required String rideId,
    required String driverId,
  });

  Future<Either<Failure, Unit>> stopStream(String rideId);

  Future<Either<Failure, Unit>> pushLocationLog({
    required String rideId,
    required double lat,
    required double lng,
    required double heading,
    required double speed,
  });

  Future<Either<Failure, Unit>> confirmPayment({
    required String rideId,
    required String studentId,
  });

  Future<Either<Failure, Unit>> markStudentPickedUp({
    required String rideId,
    required String studentId,
  });

  Future<Either<Failure, Unit>> markStudentDroppedOff({
    required String rideId,
    required String studentId,
  });

  Future<Either<Failure, Unit>> cancelRideStudent({
    required String rideId,
    required String studentId,
  });

  Future<Either<Failure, Unit>> recalculateStopOrder({
    required String rideId,
    String? addedStudentId,
    String? cancelledStudentId,
  });

  Future<Either<Failure, Unit>> completeRide({
    required String rideId,
    required String driverId,
  });

  Future<Either<Failure, Unit>> completeRouteStop({
    required String rideId,
    required int sequenceOrder,
    required List<String> studentIds,
  });

  Future<Either<Failure, Unit>> connectLocationSocket(String rideId);
  Future<Either<Failure, Unit>> disconnectLocationSocket(String rideId);
}

class StreamUrls {
  final String rtmpUrl;
  final String? watchableUrl;
  final String? hlsUrl;

  const StreamUrls({required this.rtmpUrl, this.watchableUrl, this.hlsUrl});
}
