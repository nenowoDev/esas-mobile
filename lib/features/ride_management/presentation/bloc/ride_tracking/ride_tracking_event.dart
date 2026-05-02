part of 'ride_tracking_bloc.dart';

abstract class RideTrackingEvent extends Equatable {
  const RideTrackingEvent();

  @override
  List<Object?> get props => [];
}

class RideTrackingStarted extends RideTrackingEvent {
  final String rideId;
  final String viewerUid;
  final HistoryQueryRole viewerRole;

  const RideTrackingStarted({
    required this.rideId,
    required this.viewerUid,
    required this.viewerRole,
  });

  @override
  List<Object?> get props => [rideId, viewerUid, viewerRole];
}

class RideTrackingLocationReceived extends RideTrackingEvent {
  final double lat;
  final double lng;
  final double heading;
  final double speed;
  final int timestamp;

  const RideTrackingLocationReceived({
    required this.lat,
    required this.lng,
    required this.heading,
    required this.speed,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [lat, lng, heading, speed, timestamp];
}

class RideTrackingEnded extends RideTrackingEvent {
  const RideTrackingEnded();
}

class RideTrackingReplayStarted extends RideTrackingEvent {
  const RideTrackingReplayStarted();
}

class RideTrackingReplayPaused extends RideTrackingEvent {
  const RideTrackingReplayPaused();
}

class RideTrackingReplayReset extends RideTrackingEvent {
  const RideTrackingReplayReset();
}

class RideTrackingReplayTicked extends RideTrackingEvent {
  const RideTrackingReplayTicked();
}

class RideTrackingReplaySpeedChanged extends RideTrackingEvent {
  final double speed;

  const RideTrackingReplaySpeedChanged(this.speed);

  @override
  List<Object?> get props => [speed];
}

class RideTrackingReplaySeeked extends RideTrackingEvent {
  final double progress;

  const RideTrackingReplaySeeked(this.progress);

  @override
  List<Object?> get props => [progress];
}

class RideTrackingCameraLockToggled extends RideTrackingEvent {
  const RideTrackingCameraLockToggled();
}

class _RideLoaded extends RideTrackingEvent {
  final Ride ride;
  final List<RideStudent> students;

  const _RideLoaded({required this.ride, required this.students});

  @override
  List<Object?> get props => [ride, students];
}

class _LocationHistoryLoaded extends RideTrackingEvent {
  final List<LocationLogEntry> entries;

  const _LocationHistoryLoaded(this.entries);

  @override
  List<Object?> get props => [entries];
}

class _CatchUpReceived extends RideTrackingEvent {
  final List<LocationLogEntry> entries;

  const _CatchUpReceived(this.entries);

  @override
  List<Object?> get props => [entries];
}

class _TrackingError extends RideTrackingEvent {
  final String message;

  const _TrackingError(this.message);

  @override
  List<Object?> get props => [message];
}
