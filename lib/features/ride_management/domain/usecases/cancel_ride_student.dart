import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class CancelRideStudentParams extends Equatable {
  final String rideId;
  final String studentId;

  const CancelRideStudentParams({
    required this.rideId,
    required this.studentId,
  });

  @override
  List<Object?> get props => [rideId, studentId];
}

class CancelRideStudent {
  final IRideManagementRepository repository;

  const CancelRideStudent(this.repository);

  Future<Either<Failure, Unit>> call(CancelRideStudentParams params) =>
      repository.cancelRideStudent(
        rideId: params.rideId,
        studentId: params.studentId,
      );
}
