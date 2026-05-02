import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

import '../repositories/i_ride_management_repository.dart';

class ConfirmPaymentParams extends Equatable {
  final String rideId;
  final String studentId;

  const ConfirmPaymentParams({required this.rideId, required this.studentId});

  @override
  List<Object?> get props => [rideId, studentId];
}

class ConfirmPayment {
  final IRideManagementRepository repository;

  const ConfirmPayment(this.repository);

  Future<Either<Failure, Unit>> call(ConfirmPaymentParams params) =>
      repository.confirmPayment(
        rideId: params.rideId,
        studentId: params.studentId,
      );
}
