import 'package:esas_mobile/core/errors/failure.dart';
import 'package:esas_mobile/shared/data/models/ride_student_model.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../shared/domain/entities/ride.dart';
import '../../domain/repositories/i_ride_management_repository.dart';
import '../datasources/ride_management_remote_data_source.dart';

class RideManagementRepositoryImpl implements IRideManagementRepository {
  final RideManagementRemoteDataSource remoteDataSource;

  const RideManagementRepositoryImpl({required this.remoteDataSource});

  @override
  Stream<Either<Failure, Ride>> watchActiveRide(String rideId) {
    return remoteDataSource
        .watchActiveRide(rideId)
        .map<Either<Failure, Ride>>((model) => Right(model))
        .handleError((error) => Left(ServerFailure(error.toString())));
  }

  @override
  Stream<Either<Failure, List<RideStudent>>> watchRideStudents(String rideId) {
    return remoteDataSource
        .watchRideStudents(rideId)
        .map<Either<Failure, List<RideStudent>>>((models) => Right(models))
        .handleError((error) => Left(ServerFailure(error.toString())));
  }

  @override
  Future<Either<Failure, Unit>> acceptRideStudent({
    required String rideId,
    required String studentId,
    required int currentPassengerCount,
    required int seatCapacity,
  }) async {
    try {
      await remoteDataSource.acceptRideStudent(
        rideId: rideId,
        studentId: studentId,
        currentPassengerCount: currentPassengerCount,
        seatCapacity: seatCapacity,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> rejectRideStudent({
    required String rideId,
    required String studentId,
  }) async {
    try {
      await remoteDataSource.rejectRideStudent(
        rideId: rideId,
        studentId: studentId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, StreamUrls>> requestStreamUrls({
    required String rideId,
    required String driverId,
  }) async {
    try {
      final result = await remoteDataSource.requestStreamUrls(
        rideId: rideId,
        driverId: driverId,
      );
      return Right(
        StreamUrls(
          rtmpUrl: result['rtmpUrl']!,
          watchableUrl: result['watchableUrl'],
          hlsUrl: result['hlsUrl'],
        ),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> startRide({
    required String rideId,
    required String driverId,
    required List<RideStudent> acceptedStudents,
    required double driverLat,
    required double driverLng,
  }) async {
    try {
      final streamResult = await remoteDataSource.requestStreamUrls(
        rideId: rideId,
        driverId: driverId,
      );

      final studentModels = acceptedStudents
          .map((e) => RideStudentModel.fromEntity(e))
          .toList();

      await remoteDataSource.startRide(
        rideId: rideId,
        driverId: driverId,
        acceptedStudents: studentModels,
        driverLat: driverLat,
        driverLng: driverLng,
        watchableUrl: streamResult['watchableUrl'] ?? '',
        hlsUrl: streamResult['hlsUrl'],
      );

      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> stopStream(String rideId) async {
    try {
      await remoteDataSource.stopStream(rideId);
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> pushLocationLog({
    required String rideId,
    required double lat,
    required double lng,
    required double heading,
    required double speed,
  }) async {
    try {
      await remoteDataSource.pushLocationLog(
        rideId: rideId,
        lat: lat,
        lng: lng,
        heading: heading,
        speed: speed,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> confirmPayment({
    required String rideId,
    required String studentId,
  }) async {
    try {
      await remoteDataSource.confirmPayment(
        rideId: rideId,
        studentId: studentId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> markStudentPickedUp({
    required String rideId,
    required String studentId,
  }) async {
    try {
      await remoteDataSource.markStudentPickedUp(
        rideId: rideId,
        studentId: studentId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> markStudentDroppedOff({
    required String rideId,
    required String studentId,
  }) async {
    try {
      await remoteDataSource.markStudentDroppedOff(
        rideId: rideId,
        studentId: studentId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> cancelRideStudent({
    required String rideId,
    required String studentId,
  }) async {
    try {
      await remoteDataSource.cancelRideStudent(
        rideId: rideId,
        studentId: studentId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> recalculateStopOrder({
    required String rideId,
    String? addedStudentId,
    String? cancelledStudentId,
  }) async {
    try {
      await remoteDataSource.recalculateStopOrder(
        rideId: rideId,
        addedStudentId: addedStudentId,
        cancelledStudentId: cancelledStudentId,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> completeRide({
    required String rideId,
    required String driverId,
  }) async {
    try {
      await remoteDataSource.completeRide(rideId: rideId, driverId: driverId);
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> completeRouteStop({
    required String rideId,
    required int sequenceOrder,
    required List<String> studentIds,
  }) async {
    try {
      await remoteDataSource.completeRouteStop(
        rideId: rideId,
        sequenceOrder: sequenceOrder,
        studentIds: studentIds,
      );
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> connectLocationSocket(String rideId) async {
    try {
      await remoteDataSource.connectLocationSocket(rideId);
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> disconnectLocationSocket(String rideId) async {
    try {
      await remoteDataSource.disconnectLocationSocket(rideId);
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
