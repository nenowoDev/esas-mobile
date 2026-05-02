import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class RejectRideStudentParams extends Equatable {
  final String rideId;
  final String studentId;

  const RejectRideStudentParams({
    required this.rideId,
    required this.studentId,
  });

  @override
  List<Object?> get props => [rideId, studentId];
}

class RejectRideStudent {
  final IRideManagementRepository repository;

  const RejectRideStudent(this.repository);

  Future<Either<Failure, Unit>> call(RejectRideStudentParams params) =>
      repository.rejectRideStudent(
        rideId: params.rideId,
        studentId: params.studentId,
      );
}
