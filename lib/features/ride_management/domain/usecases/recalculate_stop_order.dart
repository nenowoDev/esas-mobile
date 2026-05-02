import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class RecalculateStopOrderParams extends Equatable {
  final String rideId;
  final String addedStudentId;
  final String cancelledStudentId;

  const RecalculateStopOrderParams.accept({
    required this.rideId,
    required this.addedStudentId,
  }) : cancelledStudentId = '';

  const RecalculateStopOrderParams.cancel({
    required this.rideId,
    required this.cancelledStudentId,
  }) : addedStudentId = '';

  @override
  List<Object?> get props => [rideId, addedStudentId, cancelledStudentId];
}

class RecalculateStopOrder {
  final IRideManagementRepository repository;

  const RecalculateStopOrder(this.repository);

  Future<Either<Failure, Unit>> call(RecalculateStopOrderParams params) =>
      repository.recalculateStopOrder(
        rideId: params.rideId,
        addedStudentId:
            params.addedStudentId.isEmpty ? null : params.addedStudentId,
        cancelledStudentId: params.cancelledStudentId.isEmpty
            ? null
            : params.cancelledStudentId,
      );
}
