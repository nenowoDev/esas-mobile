part of 'active_ride_bloc.dart';

abstract class ActiveRideEvent extends Equatable {
  const ActiveRideEvent();

  @override
  List<Object?> get props => [];
}

class ActiveRideStarted extends ActiveRideEvent {
  final String rideId;
  final String driverId;

  const ActiveRideStarted({required this.rideId, required this.driverId});

  @override
  List<Object?> get props => [rideId, driverId];
}

class ActiveRideLocationTicked extends ActiveRideEvent {
  final double lat;
  final double lng;
  final double heading;
  final double speed;

  const ActiveRideLocationTicked({
    required this.lat,
    required this.lng,
    required this.heading,
    required this.speed,
  });

  @override
  List<Object?> get props => [lat, lng, heading, speed];
}

class ActiveRideStreamStartPressed extends ActiveRideEvent {
  const ActiveRideStreamStartPressed();
}

class ActiveRideStreamStopPressed extends ActiveRideEvent {
  const ActiveRideStreamStopPressed();
}

class ActiveRidePaymentConfirmed extends ActiveRideEvent {
  final String studentId;

  const ActiveRidePaymentConfirmed({required this.studentId});

  @override
  List<Object?> get props => [studentId];
}

class ActiveRideStudentCancelled extends ActiveRideEvent {
  final String studentId;

  const ActiveRideStudentCancelled({required this.studentId});

  @override
  List<Object?> get props => [studentId];
}

class ActiveRideIncomingStudentAccepted extends ActiveRideEvent {
  final String studentId;

  const ActiveRideIncomingStudentAccepted({required this.studentId});

  @override
  List<Object?> get props => [studentId];
}

class ActiveRideIncomingStudentRejected extends ActiveRideEvent {
  final String studentId;

  const ActiveRideIncomingStudentRejected({required this.studentId});

  @override
  List<Object?> get props => [studentId];
}

class ActiveRideCompleted extends ActiveRideEvent {
  const ActiveRideCompleted();
}

class ActiveRideRouteStopCompleted extends ActiveRideEvent {
  final int sequenceOrder;
  final List<String> studentIds;
  final StopType type;

  const ActiveRideRouteStopCompleted({
    required this.sequenceOrder,
    required this.studentIds,
    required this.type,
  });

  @override
  List<Object?> get props => [sequenceOrder, studentIds, type];
}

class _ActiveRideRideUpdated extends ActiveRideEvent {
  final Ride ride;

  const _ActiveRideRideUpdated(this.ride);

  @override
  List<Object?> get props => [ride];
}

class _ActiveRideStudentsUpdated extends ActiveRideEvent {
  final List<RideStudent> students;

  const _ActiveRideStudentsUpdated(this.students);

  @override
  List<Object?> get props => [students];
}

class _ActiveRideStreamError extends ActiveRideEvent {
  final String message;

  const _ActiveRideStreamError(this.message);

  @override
  List<Object?> get props => [message];
}
