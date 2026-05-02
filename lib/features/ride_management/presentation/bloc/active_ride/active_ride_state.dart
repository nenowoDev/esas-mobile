part of 'active_ride_bloc.dart';

enum ActiveRideStatus {
  initial,
  loading,
  ongoing,
  completing,
  completed,
  error,
}

enum StudentActionStatus { idle, loading, done }

class ActiveRideState extends Equatable {
  final ActiveRideStatus status;

  final Ride? ride;
  final List<RideStudent> allStudents;

  final List<RideStudent> pendingStudents;
  final List<RideStudent> activeStudents;
  final List<RideStudent> completedStudents;

  final double? currentLat;
  final double? currentLng;
  final double? currentHeading;

  final Map<String, StudentActionStatus> studentActionMap;

  final String? rideId;
  final String? driverId;

  final String? rtmpUrl;
  final String? hlsUrl;
  final String? watchableUrl;

  final bool isStreaming;

  final String? errorMessage;

  const ActiveRideState({
    this.status = ActiveRideStatus.initial,
    this.ride,
    this.allStudents = const [],
    this.pendingStudents = const [],
    this.activeStudents = const [],
    this.completedStudents = const [],
    this.currentLat,
    this.currentLng,
    this.currentHeading,
    this.studentActionMap = const {},
    this.rideId,
    this.driverId,
    this.rtmpUrl,
    this.hlsUrl,
    this.watchableUrl,
    this.isStreaming = false,
    this.errorMessage,
  });

  RouteStop? get currentStop {
    if (ride == null) return null;
    final uncompleted =
        ride!.stopOrder.where((s) => s.completedAt == null).toList()
          ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
    return uncompleted.isNotEmpty ? uncompleted.first : null;
  }

  bool get canCompleteRide {
    if (ride == null || ride!.stopOrder.isEmpty) return false;
    final allStopsDone = ride!.stopOrder.every((s) => s.completedAt != null);
    final anyAboard = allStudents.any(
      (s) =>
          s.studentStatus == StudentRideStatus.accepted ||
          s.studentStatus == StudentRideStatus.pickedUp,
    );
    return allStopsDone && !anyAboard;
  }

  StudentActionStatus studentAction(String studentId) =>
      studentActionMap[studentId] ?? StudentActionStatus.idle;

  ActiveRideState copyWith({
    ActiveRideStatus? status,
    Ride? ride,
    List<RideStudent>? allStudents,
    List<RideStudent>? pendingStudents,
    List<RideStudent>? activeStudents,
    List<RideStudent>? completedStudents,
    double? currentLat,
    double? currentLng,
    double? currentHeading,
    Map<String, StudentActionStatus>? studentActionMap,
    String? rideId,
    String? driverId,
    String? rtmpUrl,
    String? hlsUrl,
    String? watchableUrl,
    bool? isStreaming,
    String? errorMessage,
  }) {
    return ActiveRideState(
      status: status ?? this.status,
      ride: ride ?? this.ride,
      allStudents: allStudents ?? this.allStudents,
      pendingStudents: pendingStudents ?? this.pendingStudents,
      activeStudents: activeStudents ?? this.activeStudents,
      completedStudents: completedStudents ?? this.completedStudents,
      currentLat: currentLat ?? this.currentLat,
      currentLng: currentLng ?? this.currentLng,
      currentHeading: currentHeading ?? this.currentHeading,
      studentActionMap: studentActionMap ?? this.studentActionMap,
      rideId: rideId ?? this.rideId,
      driverId: driverId ?? this.driverId,
      rtmpUrl: rtmpUrl ?? this.rtmpUrl,
      hlsUrl: hlsUrl ?? this.hlsUrl,
      watchableUrl: watchableUrl ?? this.watchableUrl,
      isStreaming: isStreaming ?? this.isStreaming,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    ride,
    allStudents,
    pendingStudents,
    activeStudents,
    completedStudents,
    currentLat,
    currentLng,
    currentHeading,
    studentActionMap,
    rideId,
    driverId,
    rtmpUrl,
    hlsUrl,
    watchableUrl,
    isStreaming,
    errorMessage,
  ];
}
