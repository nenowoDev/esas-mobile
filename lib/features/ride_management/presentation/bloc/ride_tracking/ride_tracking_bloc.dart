import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;

import '../../../../../shared/data/models/location_log_model.dart';
import '../../../../../shared/domain/entities/ride.dart';
import '../../../domain/repositories/i_ride_history_repository.dart';
import '../../../data/datasources/ride_history_remote_data_source.dart';
import '../../../domain/repositories/i_ride_management_repository.dart'; 

part 'ride_tracking_event.dart';
part 'ride_tracking_state.dart';

const String _kVpsWsHost = 'esas-server.nenowo.dev';

const int _kReplayTickMs = 33;
const double _kReplayBaseMs = 24000;

class RideTrackingBloc extends Bloc<RideTrackingEvent, RideTrackingState> {
  final IRideHistoryRepository historyRepository;
  final IRideManagementRepository rideRepository;
  final fb_auth.FirebaseAuth firebaseAuth;

  StreamSubscription? _rideSubscription;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;
  Timer? _replayTimer;

  RideTrackingBloc({
    required this.historyRepository,
    required this.rideRepository,
    required this.firebaseAuth,
  }) : super(const RideTrackingState()) {
    on<RideTrackingStarted>(_onStarted);
    on<RideTrackingLocationReceived>(_onLocationReceived);
    on<RideTrackingEnded>(_onTrackingEnded);
    on<RideTrackingReplayStarted>(_onReplayStarted);
    on<RideTrackingReplayPaused>(_onReplayPaused);
    on<RideTrackingReplayReset>(_onReplayReset);
    on<RideTrackingReplayTicked>(_onReplayTicked);
    on<RideTrackingReplaySpeedChanged>(_onReplaySpeedChanged);
    on<RideTrackingReplaySeeked>(_onReplaySeeked);
    on<RideTrackingCameraLockToggled>(_onCameraLockToggled);
    on<_RideLoaded>(_onRideLoaded);
    on<_LocationHistoryLoaded>(_onLocationHistoryLoaded);
    on<_CatchUpReceived>(_onCatchUpReceived);
    on<_TrackingError>(_onError);
  }

  Future<void> _onStarted(
    RideTrackingStarted event,
    Emitter<RideTrackingState> emit,
  ) async {
    emit(state.copyWith(
      status: RideTrackingStatus.loading,
      viewerUid: event.viewerUid,
    ));

    final rideResult =
        await rideRepository.watchActiveRide(event.rideId).first;

    await rideResult.fold(
      (failure) async => add(_TrackingError(failure.message)),
      (ride) async {
        final studentsResult = await historyRepository.fetchRideStudents(
          rideId: event.rideId,
          viewerUid: event.viewerUid,
          censorOthers: kCensorOtherStudents &&
              event.viewerRole != HistoryQueryRole.driver,
        );

        await studentsResult.fold(
          (failure) async => add(_TrackingError(failure.message)),
          (students) async {
            add(_RideLoaded(ride: ride, students: students));

            final isLive = ride.rideStatus == RideStatus.open ||
                ride.rideStatus == RideStatus.full;

            if (isLive) {
              await _connectWatchSocket(event.rideId);
            } else {
              final logResult =
                  await historyRepository.fetchLocationHistory(event.rideId);
              logResult.fold(
                (failure) => add(_TrackingError(failure.message)),
                (entries) => add(_LocationHistoryLoaded(entries)),
              );
            }
          },
        );
      },
    );
  }

  void _onRideLoaded(_RideLoaded event, Emitter<RideTrackingState> emit) {
    final isLive = event.ride.rideStatus == RideStatus.open ||
        event.ride.rideStatus == RideStatus.full;

    emit(state.copyWith(
      ride: event.ride,
      students: event.students,
      mode: isLive ? RideTrackingMode.live : RideTrackingMode.historical,
    ));
  }

  void _onLocationHistoryLoaded(
    _LocationHistoryLoaded event,
    Emitter<RideTrackingState> emit,
  ) {
    emit(state.copyWith(
      status: RideTrackingStatus.ready,
      locationHistory: event.entries,
      replayStatus: ReplayStatus.idle,
      replayProgress: 0.0,
    ));
  }

  Future<void> _connectWatchSocket(String rideId) async {
    try {
      final user = firebaseAuth.currentUser;
      if (user == null) {
        add(const _TrackingError('Not authenticated'));
        return;
      }
      final token = await user.getIdToken();
      if (token == null) {
        add(const _TrackingError('Not authenticated'));
        return;
      }
      final uri = Uri(
        scheme: 'wss',
        host: _kVpsWsHost,
        port: 443,
        path: '/location/watch/$rideId',
        queryParameters: {'token': token},
      );
      _wsChannel = WebSocketChannel.connect(uri);

      _wsSubscription = _wsChannel!.stream.listen(
        _onWsMessage,
        onError: (e) => add(const _TrackingError('WebSocket error')),
        onDone: () => add(const RideTrackingEnded()),
        cancelOnError: false,
      );
    } catch (e) {
      add(_TrackingError('Failed to connect: $e'));
    }
  }

  void _onWsMessage(dynamic raw) {
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      switch (msg['type']) {
        case 'location':
          add(RideTrackingLocationReceived(
            lat: (msg['lat'] as num).toDouble(),
            lng: (msg['lng'] as num).toDouble(),
            heading: (msg['heading'] as num).toDouble(),
            speed: (msg['speed'] as num).toDouble(),
            timestamp: (msg['timestamp'] as num).toInt(),
          ));
        case 'catchUp':
          final raw = msg['entries'] as List<dynamic>;
          final entries = raw.map((e) {
            final m = e as Map<String, dynamic>;
            return LocationLogEntry(
              lat: (m['lat'] as num).toDouble(),
              lng: (m['lng'] as num).toDouble(),
              heading: (m['heading'] as num).toDouble(),
              speed: (m['speed'] as num).toDouble(),
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                (m['timestamp'] as num).toInt(),
              ),
            );
          }).toList();
          add(_CatchUpReceived(entries));
        case 'ended':
          add(const RideTrackingEnded());
      }
    } catch (_) {}
  }

  void _onLocationReceived(
    RideTrackingLocationReceived event,
    Emitter<RideTrackingState> emit,
  ) {
    final entry = LocationLogEntry(
      lat: event.lat,
      lng: event.lng,
      heading: event.heading,
      speed: event.speed,
      timestamp: DateTime.fromMillisecondsSinceEpoch(event.timestamp),
    );

    emit(state.copyWith(
      status: RideTrackingStatus.ready,
      liveDriverLat: event.lat,
      liveDriverLng: event.lng,
      liveDriverHeading: event.heading,
      liveTrail: [...state.liveTrail, entry],
    ));
  }

  void _onCatchUpReceived(
    _CatchUpReceived event,
    Emitter<RideTrackingState> emit,
  ) {
    if (event.entries.isEmpty) return;
    final last = event.entries.last;
    emit(state.copyWith(
      status: RideTrackingStatus.ready,
      liveDriverLat: last.lat,
      liveDriverLng: last.lng,
      liveDriverHeading: last.heading,
      liveTrail: [...state.liveTrail, ...event.entries],
    ));
  }

  void _onTrackingEnded(
    RideTrackingEnded event,
    Emitter<RideTrackingState> emit,
  ) {
    emit(state.copyWith(mode: RideTrackingMode.historical));
    if (state.ride != null) {
      historyRepository
          .fetchLocationHistory(state.ride!.id)
          .then((result) => result.fold(
                (f) => add(_TrackingError(f.message)),
                (entries) => add(_LocationHistoryLoaded(entries)),
              ));
    }
  }

  void _onReplayStarted(
    RideTrackingReplayStarted event,
    Emitter<RideTrackingState> emit,
  ) {
    if (state.replayHistory.isEmpty) return;
    if (state.replayDone) {
      emit(state.copyWith(replayProgress: 0.0));
    }
    emit(state.copyWith(replayStatus: ReplayStatus.playing));
    _startReplayTimer();
  }

  void _onReplayPaused(
    RideTrackingReplayPaused event,
    Emitter<RideTrackingState> emit,
  ) {
    _replayTimer?.cancel();
    emit(state.copyWith(replayStatus: ReplayStatus.paused));
  }

  void _onReplayReset(
    RideTrackingReplayReset event,
    Emitter<RideTrackingState> emit,
  ) {
    _replayTimer?.cancel();
    emit(state.copyWith(
      replayStatus: ReplayStatus.idle,
      replayProgress: 0.0,
    ));
  }

  void _onReplayTicked(
    RideTrackingReplayTicked event,
    Emitter<RideTrackingState> emit,
  ) {
    if (state.replayHistory.isEmpty) return;

    final delta = (_kReplayTickMs * state.replaySpeed) / _kReplayBaseMs;
    final next = state.replayProgress + delta;

    if (next >= 1.0) {
      _replayTimer?.cancel();
      emit(state.copyWith(
        replayProgress: 1.0,
        replayStatus: ReplayStatus.done,
      ));
    } else {
      emit(state.copyWith(replayProgress: next));
    }
  }

  void _onReplaySpeedChanged(
    RideTrackingReplaySpeedChanged event,
    Emitter<RideTrackingState> emit,
  ) {
    emit(state.copyWith(replaySpeed: event.speed));
  }

  void _onReplaySeeked(
    RideTrackingReplaySeeked event,
    Emitter<RideTrackingState> emit,
  ) {
    final p = event.progress.clamp(0.0, 1.0);
    final status = state.replayStatus == ReplayStatus.done && p < 1.0
        ? ReplayStatus.paused
        : state.replayStatus;
    emit(state.copyWith(replayProgress: p, replayStatus: status));
  }

  void _startReplayTimer() {
    _replayTimer?.cancel();
    _replayTimer = Timer.periodic(
      const Duration(milliseconds: _kReplayTickMs),
      (_) => add(const RideTrackingReplayTicked()),
    );
  }

  void _onCameraLockToggled(
    RideTrackingCameraLockToggled event,
    Emitter<RideTrackingState> emit,
  ) {
    emit(state.copyWith(
      cameraLockedToDriver: !state.cameraLockedToDriver,
    ));
  }

  void _onError(_TrackingError event, Emitter<RideTrackingState> emit) {
    emit(state.copyWith(
      status: RideTrackingStatus.error,
      errorMessage: event.message,
    ));
  }

  @override
  Future<void> close() async {
    _replayTimer?.cancel();
    _wsChannel?.sink.close(ws_status.goingAway);
    await _wsSubscription?.cancel();
    await _rideSubscription?.cancel();
    return super.close();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}
