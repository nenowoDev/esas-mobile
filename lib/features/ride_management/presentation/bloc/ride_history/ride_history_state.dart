part of 'ride_history_bloc.dart';

enum RideHistoryStatus { initial, loading, loadingMore, loaded, error }

class RideHistoryState extends Equatable {
  final RideHistoryStatus status;
  final String? uid;
  final HistoryQueryRole? role;
  final RideHistoryFilter filter;
  final List<Ride> rides;
  final DocumentSnapshot? cursor;
  final bool hasMore;
  final String? errorMessage;

  const RideHistoryState({
    this.status = RideHistoryStatus.initial,
    this.uid,
    this.role,
    this.filter = const RideHistoryFilter(),
    this.rides = const [],
    this.cursor,
    this.hasMore = true,
    this.errorMessage,
  });

  bool get isLoadingMore => status == RideHistoryStatus.loadingMore;

  RideHistoryState copyWith({
    RideHistoryStatus? status,
    String? uid,
    HistoryQueryRole? role,
    RideHistoryFilter? filter,
    List<Ride>? rides,
    DocumentSnapshot? cursor,
    bool? hasMore,
    String? errorMessage,
  }) {
    return RideHistoryState(
      status: status ?? this.status,
      uid: uid ?? this.uid,
      role: role ?? this.role,
      filter: filter ?? this.filter,
      rides: rides ?? this.rides,
      cursor: cursor ?? this.cursor,
      hasMore: hasMore ?? this.hasMore,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        uid,
        role,
        filter,
        rides,
        cursor,
        hasMore,
        errorMessage,
      ];
}
