import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:esas_mobile/shared/data/models/location_log_model.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';

enum HistoryQueryRole { driver, guardian }

class RideHistoryFilter {
  final RideStatus? status;
  final TripDirection? direction;
  final DateTime? fromDate;
  final DateTime? toDate;

  const RideHistoryFilter({
    this.status,
    this.direction,
    this.fromDate,
    this.toDate,
  });

  RideHistoryFilter copyWith({
    RideStatus? status,
    TripDirection? direction,
    DateTime? fromDate,
    DateTime? toDate,
    bool clearStatus = false,
    bool clearDirection = false,
    bool clearFromDate = false,
    bool clearToDate = false,
  }) {
    return RideHistoryFilter(
      status: clearStatus ? null : status ?? this.status,
      direction: clearDirection ? null : direction ?? this.direction,
      fromDate: clearFromDate ? null : fromDate ?? this.fromDate,
      toDate: clearToDate ? null : toDate ?? this.toDate,
    );
  }
}

abstract class IRideHistoryRepository {
  Future<Either<Failure, RideHistoryPage>> fetchRides({
    required String uid,
    required HistoryQueryRole role,
    required RideHistoryFilter filter,
    required int pageSize,
    DocumentSnapshot? cursor,
  });

  Stream<Either<Failure, Ride>> watchRide(String rideId);

  Future<Either<Failure, List<LocationLogEntry>>> fetchLocationHistory(
      String rideId);

  Future<Either<Failure, List<RideStudent>>> fetchRideStudents({
    required String rideId,
    required String viewerUid,
    required bool censorOthers,
  });
}

class RideHistoryPage {
  final List<Ride> rides;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
  final int guardianOffset;

  const RideHistoryPage({
    required this.rides,
    required this.lastDocument,
    required this.hasMore,
    this.guardianOffset = 0,
  });
}
