import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../../shared/domain/entities/ride.dart';
import '../../../domain/usecases/accept_ride_student.dart';
import '../../../domain/usecases/reject_ride_student.dart';
import '../../../domain/usecases/start_ride.dart';
import '../../../domain/usecases/watch_active_ride.dart';
import '../../../domain/usecases/watch_ride_students.dart';

part 'ride_dispatch_event.dart';
part 'ride_dispatch_state.dart';

class RideDispatchBloc extends Bloc<RideDispatchEvent, RideDispatchState> {
  final WatchActiveRide watchActiveRide;
  final WatchRideStudents watchRideStudents;
  final AcceptRideStudent acceptRideStudent;
  final RejectRideStudent rejectRideStudent;
  final StartRide startRide;

  StreamSubscription? _rideSubscription;
  StreamSubscription? _studentsSubscription;

  String? _rideId;

  RideDispatchBloc({
    required this.watchActiveRide,
    required this.watchRideStudents,
    required this.acceptRideStudent,
    required this.rejectRideStudent,
    required this.startRide,
  }) : super(const RideDispatchState()) {
    on<RideDispatchStarted>(_onStarted);
    on<RideDispatchStudentAccepted>(_onStudentAccepted);
    on<RideDispatchStudentRejected>(_onStudentRejected);
    on<RideDispatchStartRidePressed>(_onStartRidePressed);
    on<_RideUpdated>(_onRideUpdated);
    on<_StudentsUpdated>(_onStudentsUpdated);
    on<_StreamError>(_onStreamError);
  }

  Future<void> _onStarted(
    RideDispatchStarted event,
    Emitter<RideDispatchState> emit,
  ) async {
    _rideId = event.rideId;

    emit(state.copyWith(
      status: RideDispatchStatus.loading,
      seatCapacity: event.seatCapacity,
    ));

    await _rideSubscription?.cancel();
    await _studentsSubscription?.cancel();

    _rideSubscription = watchActiveRide(event.rideId).listen(
      (result) => result.fold(
        (failure) => add(_StreamError(failure.message)),
        (ride) => add(_RideUpdated(ride)),
      ),
    );

    _studentsSubscription = watchRideStudents(event.rideId).listen(
      (result) => result.fold(
        (failure) => add(_StreamError(failure.message)),
        (students) => add(_StudentsUpdated(students)),
      ),
    );
  }

  void _onRideUpdated(_RideUpdated event, Emitter<RideDispatchState> emit) {
    emit(state.copyWith(
      status: RideDispatchStatus.ready,
      ride: event.ride,
    ));
  }

  void _onStudentsUpdated(
    _StudentsUpdated event,
    Emitter<RideDispatchState> emit,
  ) {
    final pending = event.students
        .where((s) => s.studentStatus == StudentRideStatus.pending)
        .toList();
    final accepted = event.students
        .where((s) => s.studentStatus == StudentRideStatus.accepted)
        .toList();

    emit(state.copyWith(
      allStudents: event.students,
      pendingStudents: pending,
      acceptedStudents: accepted,
    ));
  }

  Future<void> _onStudentAccepted(
    RideDispatchStudentAccepted event,
    Emitter<RideDispatchState> emit,
  ) async {
    if (_rideId == null) return;

    emit(state.copyWith(
      acceptingStudentIds: {...state.acceptingStudentIds, event.studentId},
    ));

    final result = await acceptRideStudent(
      AcceptRideStudentParams(
        rideId: _rideId!,
        studentId: event.studentId,
        currentPassengerCount: state.passengerCount,
        seatCapacity: state.seatCapacity,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        acceptingStudentIds: _removeFrom(
          state.acceptingStudentIds,
          event.studentId,
        ),
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(
        acceptingStudentIds: _removeFrom(
          state.acceptingStudentIds,
          event.studentId,
        ),
      )),
    );
  }

  Future<void> _onStudentRejected(
    RideDispatchStudentRejected event,
    Emitter<RideDispatchState> emit,
  ) async {
    if (_rideId == null) return;

    emit(state.copyWith(
      rejectingStudentIds: {...state.rejectingStudentIds, event.studentId},
    ));

    final result = await rejectRideStudent(
      RejectRideStudentParams(
        rideId: _rideId!,
        studentId: event.studentId,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        rejectingStudentIds: _removeFrom(
          state.rejectingStudentIds,
          event.studentId,
        ),
        errorMessage: failure.message,
      )),
      (_) {
        // If that was the last live request, the data source tears the (not-yet-
        // started) ride down and releases the driver. Navigate back to the
        // dashboard instead of waiting for the ride-gone stream error.
        final liveRemaining = state.allStudents.where((s) =>
            s.studentId != event.studentId &&
            (s.studentStatus == StudentRideStatus.pending ||
                s.studentStatus == StudentRideStatus.accepted));
        if (liveRemaining.isEmpty) {
          emit(state.copyWith(status: RideDispatchStatus.released));
          return;
        }
        emit(state.copyWith(
          rejectingStudentIds: _removeFrom(
            state.rejectingStudentIds,
            event.studentId,
          ),
        ));
      },
    );
  }

  Future<void> _onStartRidePressed(
    RideDispatchStartRidePressed event,
    Emitter<RideDispatchState> emit,
  ) async {
    if (_rideId == null || state.acceptedStudents.isEmpty) return;

    emit(state.copyWith(status: RideDispatchStatus.startingRide));

    Position position;
    try {

      position = await Geolocator.getCurrentPosition();
    } catch (e) {
      emit(state.copyWith(
        status: RideDispatchStatus.ready,
        errorMessage: 'Could not obtain GPS position: $e',
      ));
      return;
    }

    final result = await startRide(
      StartRideParams(
        rideId: _rideId!,
        driverId: event.driverId,
        acceptedStudents: state.acceptedStudents,
        driverLat: position.latitude,
        driverLng: position.longitude,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        status: RideDispatchStatus.ready,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(status: RideDispatchStatus.navigating)),
    );
  }

  void _onStreamError(_StreamError event, Emitter<RideDispatchState> emit) {
    // Backstop: if the ride doc vanished (torn down after the last request was
    // rejected) the watcher reports "not found" — treat that as a clean release
    // rather than an error screen.
    if (event.message.toLowerCase().contains('not found')) {
      emit(state.copyWith(status: RideDispatchStatus.released));
      return;
    }
    emit(state.copyWith(
      status: RideDispatchStatus.error,
      errorMessage: event.message,
    ));
  }

  Set<String> _removeFrom(Set<String> set, String id) =>
      {...set}..remove(id);

  @override
  Future<void> close() async {
    await _rideSubscription?.cancel();
    await _studentsSubscription?.cancel();
    return super.close();
  }
}
