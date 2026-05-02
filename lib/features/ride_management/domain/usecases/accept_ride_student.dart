import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class AcceptRideStudentParams extends Equatable {
  final String rideId;
  final String studentId;
  final int currentPassengerCount;
  final int seatCapacity;

  const AcceptRideStudentParams({
    required this.rideId,
    required this.studentId,
    required this.currentPassengerCount,
    required this.seatCapacity,
  });

  @override
  List<Object?> get props =>
      [rideId, studentId, currentPassengerCount, seatCapacity];
}

class AcceptRideStudent {
  final IRideManagementRepository repository;

  const AcceptRideStudent(this.repository);

  Future<Either<Failure, Unit>> call(AcceptRideStudentParams params) =>
      repository.acceptRideStudent(
        rideId: params.rideId,
        studentId: params.studentId,
        currentPassengerCount: params.currentPassengerCount,
        seatCapacity: params.seatCapacity,
      );
}
