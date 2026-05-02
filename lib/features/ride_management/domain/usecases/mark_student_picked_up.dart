import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class MarkStudentPickedUpParams extends Equatable {
  final String rideId;
  final String studentId;

  const MarkStudentPickedUpParams({
    required this.rideId,
    required this.studentId,
  });

  @override
  List<Object?> get props => [rideId, studentId];
}

class MarkStudentPickedUp {
  final IRideManagementRepository repository;

  const MarkStudentPickedUp(this.repository);

  Future<Either<Failure, Unit>> call(MarkStudentPickedUpParams params) =>
      repository.markStudentPickedUp(
        rideId: params.rideId,
        studentId: params.studentId,
      );
}
