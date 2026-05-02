import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class MarkStudentDroppedOffParams extends Equatable {
  final String rideId;
  final String studentId;

  const MarkStudentDroppedOffParams({
    required this.rideId,
    required this.studentId,
  });

  @override
  List<Object?> get props => [rideId, studentId];
}

class MarkStudentDroppedOff {
  final IRideManagementRepository repository;

  const MarkStudentDroppedOff(this.repository);

  Future<Either<Failure, Unit>> call(MarkStudentDroppedOffParams params) =>
      repository.markStudentDroppedOff(
        rideId: params.rideId,
        studentId: params.studentId,
      );
}
