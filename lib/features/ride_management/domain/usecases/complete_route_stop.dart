import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class CompleteRouteStopParams extends Equatable {
  final String rideId;
  final int sequenceOrder;
  final List<String> studentIds;

  const CompleteRouteStopParams({
    required this.rideId,
    required this.sequenceOrder,
    required this.studentIds,
  });

  @override
  List<Object?> get props => [rideId, sequenceOrder, studentIds];
}

class CompleteRouteStop {
  final IRideManagementRepository repository;

  const CompleteRouteStop(this.repository);

  Future<Either<Failure, Unit>> call(CompleteRouteStopParams params) =>
      repository.completeRouteStop(
        rideId: params.rideId,
        sequenceOrder: params.sequenceOrder,
        studentIds: params.studentIds,
      );
}
