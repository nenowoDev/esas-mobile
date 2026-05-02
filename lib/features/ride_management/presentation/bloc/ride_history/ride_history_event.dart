part of 'ride_history_bloc.dart';

abstract class RideHistoryEvent extends Equatable {
  const RideHistoryEvent();

  @override
  List<Object?> get props => [];
}

class RideHistoryStarted extends RideHistoryEvent {
  final String uid;
  final HistoryQueryRole role;

  const RideHistoryStarted({required this.uid, required this.role});

  @override
  List<Object?> get props => [uid, role];
}

class RideHistoryNextPageRequested extends RideHistoryEvent {
  const RideHistoryNextPageRequested();
}

class RideHistoryFilterChanged extends RideHistoryEvent {
  final RideHistoryFilter filter;

  const RideHistoryFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class RideHistoryRefreshRequested extends RideHistoryEvent {
  const RideHistoryRefreshRequested();
}

class _RideHistoryRideUpdated extends RideHistoryEvent {
  final Ride ride;

  const _RideHistoryRideUpdated(this.ride);

  @override
  List<Object?> get props => [ride];
}
