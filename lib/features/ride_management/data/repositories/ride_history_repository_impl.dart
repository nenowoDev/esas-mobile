import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:esas_mobile/shared/data/models/location_log_model.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';

import '../../domain/repositories/i_ride_history_repository.dart';
import '../datasources/ride_history_remote_data_source.dart';

class RideHistoryRepositoryImpl implements IRideHistoryRepository {
  final RideHistoryRemoteDataSource remoteDataSource;

  const RideHistoryRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, RideHistoryPage>> fetchRides({
    required String uid,
    required HistoryQueryRole role,
    required RideHistoryFilter filter,
    required int pageSize,
    DocumentSnapshot? cursor,
  }) async {
    try {
      final page = await remoteDataSource.fetchRides(
        uid: uid,
        role: role,
        filter: filter,
        pageSize: pageSize,
        cursor: cursor,
      );
      return Right(page);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Stream<Either<Failure, Ride>> watchRide(String rideId) {
    return remoteDataSource
        .watchRide(rideId)
        .map<Either<Failure, Ride>>((model) => Right(model))
        .handleError((error) => Left(ServerFailure(error.toString())));
  }

  @override
  Future<Either<Failure, List<LocationLogEntry>>> fetchLocationHistory(
      String rideId) async {
    try {
      final entries = await remoteDataSource.fetchLocationHistory(rideId);
      return Right(entries);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<RideStudent>>> fetchRideStudents({
    required String rideId,
    required String viewerUid,
    required bool censorOthers,
  }) async {
    try {
      final students = await remoteDataSource.fetchRideStudents(
        rideId: rideId,
        viewerUid: viewerUid,
        censorOthers: censorOthers,
      );
      return Right(students);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
