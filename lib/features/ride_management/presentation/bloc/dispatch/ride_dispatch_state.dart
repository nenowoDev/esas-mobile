part of 'ride_dispatch_bloc.dart';

enum RideDispatchStatus {
  initial,
  loading,
  ready,
  startingRide,
  navigating,
  released, // last request rejected → ride torn down, return to dashboard
  error,
}

class RideDispatchState extends Equatable {
  final RideDispatchStatus status;

  final Ride? ride;
  final List<RideStudent> allStudents;

  final List<RideStudent> pendingStudents;
  final List<RideStudent> acceptedStudents;

  final int seatCapacity;

  final Set<String> acceptingStudentIds;
  final Set<String> rejectingStudentIds;

  final String? errorMessage;

  const RideDispatchState({
    this.status = RideDispatchStatus.initial,
    this.ride,
    this.allStudents = const [],
    this.pendingStudents = const [],
    this.acceptedStudents = const [],
    this.seatCapacity = 0,
    this.acceptingStudentIds = const {},
    this.rejectingStudentIds = const {},
    this.errorMessage,
  });

  bool get canStartRide =>
      acceptedStudents.isNotEmpty &&
      status == RideDispatchStatus.ready;

  int get passengerCount => acceptedStudents.length;

  bool get isFull => passengerCount >= seatCapacity && seatCapacity > 0;

  RideDispatchState copyWith({
    RideDispatchStatus? status,
    Ride? ride,
    List<RideStudent>? allStudents,
    List<RideStudent>? pendingStudents,
    List<RideStudent>? acceptedStudents,
    int? seatCapacity,
    Set<String>? acceptingStudentIds,
    Set<String>? rejectingStudentIds,
    String? errorMessage,
  }) {
    return RideDispatchState(
      status: status ?? this.status,
      ride: ride ?? this.ride,
      allStudents: allStudents ?? this.allStudents,
      pendingStudents: pendingStudents ?? this.pendingStudents,
      acceptedStudents: acceptedStudents ?? this.acceptedStudents,
      seatCapacity: seatCapacity ?? this.seatCapacity,
      acceptingStudentIds: acceptingStudentIds ?? this.acceptingStudentIds,
      rejectingStudentIds: rejectingStudentIds ?? this.rejectingStudentIds,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    ride,
    allStudents,
    pendingStudents,
    acceptedStudents,
    seatCapacity,
    acceptingStudentIds,
    rejectingStudentIds,
    errorMessage,
  ];
}
