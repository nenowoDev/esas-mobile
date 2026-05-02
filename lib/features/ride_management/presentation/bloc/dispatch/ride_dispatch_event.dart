part of 'ride_dispatch_bloc.dart';

abstract class RideDispatchEvent extends Equatable {
  const RideDispatchEvent();

  @override
  List<Object?> get props => [];
}

class RideDispatchStarted extends RideDispatchEvent {
  final String rideId;
  final int seatCapacity;

  const RideDispatchStarted({
    required this.rideId,
    required this.seatCapacity,
  });

  @override
  List<Object?> get props => [rideId, seatCapacity];
}

class RideDispatchStudentAccepted extends RideDispatchEvent {
  final String studentId;

  const RideDispatchStudentAccepted({required this.studentId});

  @override
  List<Object?> get props => [studentId];
}

class RideDispatchStudentRejected extends RideDispatchEvent {
  final String studentId;

  const RideDispatchStudentRejected({required this.studentId});

  @override
  List<Object?> get props => [studentId];
}

class RideDispatchStartRidePressed extends RideDispatchEvent {
  final String driverId;

  const RideDispatchStartRidePressed({required this.driverId});

  @override
  List<Object?> get props => [driverId];
}

class _RideUpdated extends RideDispatchEvent {
  final Ride ride;

  const _RideUpdated(this.ride);

  @override
  List<Object?> get props => [ride];
}

class _StudentsUpdated extends RideDispatchEvent {
  final List<RideStudent> students;

  const _StudentsUpdated(this.students);

  @override
  List<Object?> get props => [students];
}

class _StreamError extends RideDispatchEvent {
  final String message;

  const _StreamError(this.message);

  @override
  List<Object?> get props => [message];
}
