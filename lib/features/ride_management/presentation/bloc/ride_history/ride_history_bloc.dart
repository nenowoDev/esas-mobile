import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';

import '../../../domain/repositories/i_ride_history_repository.dart';

part 'ride_history_event.dart';
part 'ride_history_state.dart';

const int kHistoryPageSize = 15;

class RideHistoryBloc extends Bloc<RideHistoryEvent, RideHistoryState> {
  final IRideHistoryRepository repository;

  final Map<String, StreamSubscription> _liveSubscriptions = {};

  RideHistoryBloc({required this.repository})
      : super(const RideHistoryState()) {
    on<RideHistoryStarted>(_onStarted);
    on<RideHistoryNextPageRequested>(_onNextPage);
    on<RideHistoryFilterChanged>(_onFilterChanged);
    on<RideHistoryRefreshRequested>(_onRefresh);
    on<_RideHistoryRideUpdated>(_onRideUpdated);
  }

  Future<void> _onStarted(
    RideHistoryStarted event,
    Emitter<RideHistoryState> emit,
  ) async {
    _cancelAllLiveSubscriptions();
    emit(state.copyWith(
      status: RideHistoryStatus.loading,
      uid: event.uid,
      role: event.role,
      rides: [],
      cursor: null,
      hasMore: true,
    ));
    await _loadPage(emit);
  }

  Future<void> _onNextPage(
    RideHistoryNextPageRequested event,
    Emitter<RideHistoryState> emit,
  ) async {
    if (state.role == HistoryQueryRole.guardian) return;
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(status: RideHistoryStatus.loadingMore));
    await _loadPage(emit);
  }

  Future<void> _onFilterChanged(
    RideHistoryFilterChanged event,
    Emitter<RideHistoryState> emit,
  ) async {
    _cancelAllLiveSubscriptions();
    emit(state.copyWith(
      status: RideHistoryStatus.loading,
      filter: event.filter,
      rides: [],
      cursor: null,
      hasMore: true,
    ));
    await _loadPage(emit);
  }

  Future<void> _onRefresh(
    RideHistoryRefreshRequested event,
    Emitter<RideHistoryState> emit,
  ) async {
    _cancelAllLiveSubscriptions();
    emit(state.copyWith(
      status: RideHistoryStatus.loading,
      rides: [],
      cursor: null,
      hasMore: true,
    ));
    await _loadPage(emit);
  }

  void _onRideUpdated(
    _RideHistoryRideUpdated event,
    Emitter<RideHistoryState> emit,
  ) {
    final updatedRides = state.rides.map((r) {
      return r.id == event.ride.id ? event.ride : r;
    }).toList();
    emit(state.copyWith(rides: updatedRides));
  }

  Future<void> _loadPage(Emitter<RideHistoryState> emit) async {
    final result = await repository.fetchRides(
      uid: state.uid!,
      role: state.role!,
      filter: state.filter,
      pageSize: kHistoryPageSize,
      cursor: state.cursor,
    );

    result.fold(
      (failure) => emit(state.copyWith(
        status: RideHistoryStatus.error,
        errorMessage: failure.message,
      )),
      (page) {
        final allRides = [...state.rides, ...page.rides];
        emit(state.copyWith(
          status: RideHistoryStatus.loaded,
          rides: allRides,
          cursor: page.lastDocument,
          hasMore: page.hasMore,
        ));

        _subscribeToOngoingRides(page.rides);
      },
    );
  }

  void _subscribeToOngoingRides(List<Ride> newRides) {
    for (final ride in newRides) {
      final isOngoing = ride.rideStatus == RideStatus.open ||
          ride.rideStatus == RideStatus.full;

      if (!isOngoing) continue;
      if (_liveSubscriptions.containsKey(ride.id)) continue;

      final sub = repository.watchRide(ride.id).listen(
        (result) => result.fold(
          (_) {},
          (updatedRide) => add(_RideHistoryRideUpdated(updatedRide)),
        ),
      );
      _liveSubscriptions[ride.id] = sub;
    }

    final completedIds = _liveSubscriptions.keys.where((id) {
      final ride = state.rides.firstWhereOrNull((r) => r.id == id);
      return ride != null && ride.rideStatus == RideStatus.completed;
    }).toList();

    for (final id in completedIds) {
      _liveSubscriptions[id]?.cancel();
      _liveSubscriptions.remove(id);
    }
  }

  void _cancelAllLiveSubscriptions() {
    for (final sub in _liveSubscriptions.values) {
      sub.cancel();
    }
    _liveSubscriptions.clear();
  }

  @override
  Future<void> close() async {
    _cancelAllLiveSubscriptions();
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
