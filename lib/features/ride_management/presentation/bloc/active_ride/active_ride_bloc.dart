import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:esas_mobile/core/errors/failure.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../../shared/domain/entities/ride.dart';
import '../../../domain/usecases/cancel_ride_student.dart';
import '../../../domain/usecases/complete_ride.dart';
import '../../../domain/usecases/complete_route_stop.dart';
import '../../../domain/usecases/confirm_payment.dart';
import '../../../domain/usecases/push_location_log.dart';
import '../../../domain/usecases/accept_ride_student.dart';
import '../../../domain/usecases/reject_ride_student.dart';
import '../../../domain/usecases/recalculate_stop_order.dart';
import '../../../domain/usecases/watch_active_ride.dart';
import '../../../domain/usecases/watch_ride_students.dart';
import '../../../domain/repositories/i_ride_management_repository.dart';

part 'active_ride_event.dart';
part 'active_ride_state.dart';

const int kGpsIntervalSeconds = 5;

class ActiveRideBloc extends Bloc<ActiveRideEvent, ActiveRideState> {
  final WatchActiveRide watchActiveRide;
  final WatchRideStudents watchRideStudents;
  final PushLocationLog pushLocationLog;
  final ConfirmPayment confirmPayment;
  final CompleteRouteStop completeRouteStop;
  final CancelRideStudent cancelRideStudent;
  final AcceptRideStudent acceptRideStudent;
  final RejectRideStudent rejectRideStudent;
  final RecalculateStopOrder recalculateStopOrder;
  final CompleteRide completeRide;
  final IRideManagementRepository repository;

  StreamSubscription? _rideSubscription;
  StreamSubscription? _studentsSubscription;
  Timer? _gpsTimer;

  ActiveRideBloc({
    required this.watchActiveRide,
    required this.watchRideStudents,
    required this.pushLocationLog,
    required this.confirmPayment,
    required this.completeRouteStop,
    required this.cancelRideStudent,
    required this.acceptRideStudent,
    required this.rejectRideStudent,
    required this.recalculateStopOrder,
    required this.completeRide,
    required this.repository,
  }) : super(const ActiveRideState()) {
    on<ActiveRideStarted>(_onStarted);
    on<ActiveRideLocationTicked>(_onLocationTicked);
    on<ActiveRideStreamStartPressed>(_onStreamStartPressed);
    on<ActiveRideStreamStopPressed>(_onStreamStopPressed);
    on<ActiveRidePaymentConfirmed>(_onPaymentConfirmed);
    on<ActiveRideRouteStopCompleted>(_onRouteStopCompleted);
    on<ActiveRideStudentCancelled>(_onStudentCancelled);
    on<ActiveRideIncomingStudentAccepted>(_onIncomingStudentAccepted);
    on<ActiveRideIncomingStudentRejected>(_onIncomingStudentRejected);
    on<ActiveRideCompleted>(_onRideCompleted);
    on<_ActiveRideRideUpdated>(_onRideUpdated);
    on<_ActiveRideStudentsUpdated>(_onStudentsUpdated);
    on<_ActiveRideStreamError>(_onStreamError);
  }

  Future<void> _onStarted(
    ActiveRideStarted event,
    Emitter<ActiveRideState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ActiveRideStatus.loading,
        rideId: event.rideId,
        driverId: event.driverId,
      ),
    );

    await _rideSubscription?.cancel();
    await _studentsSubscription?.cancel();
    _gpsTimer?.cancel();

    _rideSubscription = watchActiveRide(event.rideId).listen(
      (result) => result.fold(
        (failure) => add(_ActiveRideStreamError(failure.message)),
        (ride) => add(_ActiveRideRideUpdated(ride)),
      ),
    );

    _studentsSubscription = watchRideStudents(event.rideId).listen(
      (result) => result.fold(
        (failure) => add(_ActiveRideStreamError(failure.message)),
        (students) => add(_ActiveRideStudentsUpdated(students)),
      ),
    );

    repository.connectLocationSocket(event.rideId).catchError((Object error) {
      return Left<Failure, Unit>(ServerFailure(error.toString()));
    });

    _startGpsTimer(event.rideId);

    final streamResult = await repository.requestStreamUrls(
      rideId: event.rideId,
      driverId: event.driverId,
    );
    streamResult.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (urls) => emit(
        state.copyWith(
          rtmpUrl: urls.rtmpUrl,
          watchableUrl: urls.watchableUrl,
          hlsUrl: urls.hlsUrl,
        ),
      ),
    );
  }

  void _startGpsTimer(String rideId) {
    _gpsTimer = Timer.periodic(const Duration(seconds: kGpsIntervalSeconds), (
      _,
    ) async {
      try {
        final position = await Geolocator.getCurrentPosition();
        add(
          ActiveRideLocationTicked(
            lat: position.latitude,
            lng: position.longitude,
            heading: position.heading,
            speed: position.speed,
          ),
        );
      } catch (_) {
      }
    });
  }

  void _onRideUpdated(
    _ActiveRideRideUpdated event,
    Emitter<ActiveRideState> emit,
  ) {
    emit(
      state.copyWith(
        status: ActiveRideStatus.ongoing,
        ride: event.ride,
        watchableUrl: state.watchableUrl ?? event.ride.youtubeUrl,
        hlsUrl: state.hlsUrl ?? event.ride.youtubeUrl,
      ),
    );
  }

  void _onStudentsUpdated(
    _ActiveRideStudentsUpdated event,
    Emitter<ActiveRideState> emit,
  ) {
    final pending = event.students
        .where((s) => s.studentStatus == StudentRideStatus.pending)
        .toList();

    final active = event.students
        .where(
          (s) =>
              s.studentStatus == StudentRideStatus.accepted ||
              s.studentStatus == StudentRideStatus.pickedUp,
        )
        .toList();

    final completed = event.students
        .where(
          (s) =>
              s.studentStatus == StudentRideStatus.droppedOff ||
              s.studentStatus == StudentRideStatus.cancelled ||
              s.studentStatus == StudentRideStatus.rejected,
        )
        .toList();

    emit(
      state.copyWith(
        allStudents: event.students,
        pendingStudents: pending,
        activeStudents: active,
        completedStudents: completed,
      ),
    );
  }

  Future<void> _onLocationTicked(
    ActiveRideLocationTicked event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null) return;

    emit(
      state.copyWith(
        currentLat: event.lat,
        currentLng: event.lng,
        currentHeading: event.heading,
      ),
    );

    pushLocationLog(
      PushLocationLogParams(
        rideId: state.rideId!,
        lat: event.lat,
        lng: event.lng,
        heading: event.heading,
        speed: event.speed,
      ),
    );
  }

  void _onStreamStartPressed(
    ActiveRideStreamStartPressed event,
    Emitter<ActiveRideState> emit,
  ) {
    if (state.rtmpUrl == null) {
      emit(state.copyWith(errorMessage: 'Stream URL not available'));
      return;
    }
    emit(state.copyWith(isStreaming: true));
  }

  void _onStreamStopPressed(
    ActiveRideStreamStopPressed event,
    Emitter<ActiveRideState> emit,
  ) {
    emit(state.copyWith(isStreaming: false));
  }

  Future<void> _onPaymentConfirmed(
    ActiveRidePaymentConfirmed event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null) return;
    _setStudentAction(emit, event.studentId, StudentActionStatus.loading);

    final result = await confirmPayment(
      ConfirmPaymentParams(rideId: state.rideId!, studentId: event.studentId),
    );

    result.fold(
      (failure) {
        _setStudentAction(emit, event.studentId, StudentActionStatus.idle);
        emit(state.copyWith(errorMessage: failure.message));
      },
      (_) => _setStudentAction(emit, event.studentId, StudentActionStatus.done),
    );
  }

  Future<void> _onRouteStopCompleted(
    ActiveRideRouteStopCompleted event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null) return;

    for (final id in event.studentIds) {
      _setStudentAction(emit, id, StudentActionStatus.loading);
    }

    final result = await completeRouteStop(
      CompleteRouteStopParams(
        rideId: state.rideId!,
        sequenceOrder: event.sequenceOrder,
        studentIds: event.studentIds,
      ),
    );

    result.fold(
      (failure) {
        for (final id in event.studentIds) {
          _setStudentAction(emit, id, StudentActionStatus.idle);
        }
        emit(state.copyWith(errorMessage: failure.message));
      },
      (_) {
        for (final id in event.studentIds) {
          _setStudentAction(emit, id, StudentActionStatus.done);
        }
      },
    );
  }

  Future<void> _onStudentCancelled(
    ActiveRideStudentCancelled event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null) return;
    _setStudentAction(emit, event.studentId, StudentActionStatus.loading);

    final result = await cancelRideStudent(
      CancelRideStudentParams(
        rideId: state.rideId!,
        studentId: event.studentId,
      ),
    );

    result.fold(
      (failure) {
        _setStudentAction(emit, event.studentId, StudentActionStatus.idle);
        emit(state.copyWith(errorMessage: failure.message));
      },
      (_) {
        _setStudentAction(emit, event.studentId, StudentActionStatus.done);
        recalculateStopOrder(
          RecalculateStopOrderParams.cancel(
            rideId: state.rideId!,
            cancelledStudentId: event.studentId,
          ),
        );
      },
    );
  }

  Future<void> _onIncomingStudentAccepted(
    ActiveRideIncomingStudentAccepted event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null || state.ride == null) return;
    _setStudentAction(emit, event.studentId, StudentActionStatus.loading);

    final seatCapacity = state.ride!.driverSnapshot.vehicleInfo.seatCapacity
        .toInt();

    final result = await acceptRideStudent(
      AcceptRideStudentParams(
        rideId: state.rideId!,
        studentId: event.studentId,
        currentPassengerCount: state.activeStudents.length,
        seatCapacity: seatCapacity,
      ),
    );

    result.fold(
      (failure) {
        _setStudentAction(emit, event.studentId, StudentActionStatus.idle);
        emit(state.copyWith(errorMessage: failure.message));
      },
      (_) {
        _setStudentAction(emit, event.studentId, StudentActionStatus.done);
        recalculateStopOrder(
          RecalculateStopOrderParams.accept(
            rideId: state.rideId!,
            addedStudentId: event.studentId,
          ),
        );
      },
    );
  }

  Future<void> _onIncomingStudentRejected(
    ActiveRideIncomingStudentRejected event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null) return;
    _setStudentAction(emit, event.studentId, StudentActionStatus.loading);

    final result = await rejectRideStudent(
      RejectRideStudentParams(
        rideId: state.rideId!,
        studentId: event.studentId,
      ),
    );

    result.fold(
      (failure) {
        _setStudentAction(emit, event.studentId, StudentActionStatus.idle);
        emit(state.copyWith(errorMessage: failure.message));
      },
      (_) => _setStudentAction(emit, event.studentId, StudentActionStatus.done),
    );
  }

  Future<void> _onRideCompleted(
    ActiveRideCompleted event,
    Emitter<ActiveRideState> emit,
  ) async {
    if (state.rideId == null || state.driverId == null) return;

    emit(state.copyWith(status: ActiveRideStatus.completing));
    _gpsTimer?.cancel();

    if (state.isStreaming) {
      emit(state.copyWith(isStreaming: false));
    }

    final result = await completeRide(
      CompleteRideParams(rideId: state.rideId!, driverId: state.driverId!),
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ActiveRideStatus.ongoing,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(state.copyWith(status: ActiveRideStatus.completed)),
    );
  }

  void _onStreamError(
    _ActiveRideStreamError event,
    Emitter<ActiveRideState> emit,
  ) {
    emit(
      state.copyWith(
        status: ActiveRideStatus.error,
        errorMessage: event.message,
      ),
    );
  }

  void _setStudentAction(
    Emitter<ActiveRideState> emit,
    String studentId,
    StudentActionStatus status,
  ) {
    emit(
      state.copyWith(
        studentActionMap: {...state.studentActionMap, studentId: status},
      ),
    );
  }

  @override
  Future<void> close() async {
    _gpsTimer?.cancel();
    await _rideSubscription?.cancel();
    await _studentsSubscription?.cancel();
    return super.close();
  }
}
