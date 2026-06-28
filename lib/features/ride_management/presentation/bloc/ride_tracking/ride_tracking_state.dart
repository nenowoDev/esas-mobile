part of 'ride_tracking_bloc.dart';

enum RideTrackingMode { live, historical }

enum RideTrackingStatus { initial, loading, ready, error }

enum ReplayStatus { idle, playing, paused, done }

class RideTrackingState extends Equatable {
  final RideTrackingStatus status;
  final RideTrackingMode? mode;

  final Ride? ride;
  final List<RideStudent> students;
  final String? viewerUid;

  final double? liveDriverLat;
  final double? liveDriverLng;
  final double? liveDriverHeading;

  final List<LocationLogEntry> liveTrail;

  final List<LocationLogEntry> locationHistory;

  final ReplayStatus replayStatus;
  final double replayProgress;
  final double replaySpeed;

  final bool cameraLockedToDriver;

  final String? errorMessage;

  const RideTrackingState({
    this.status = RideTrackingStatus.initial,
    this.mode,
    this.ride,
    this.students = const [],
    this.viewerUid,
    this.liveDriverLat,
    this.liveDriverLng,
    this.liveDriverHeading,
    this.liveTrail = const [],
    this.locationHistory = const [],
    this.replayStatus = ReplayStatus.idle,
    this.replayProgress = 0.0,
    this.replaySpeed = 1.0,
    this.cameraLockedToDriver = true,
    this.errorMessage,
  });

  List<LocationLogEntry> get replayHistory =>
      mode == RideTrackingMode.historical ? slicedLocationHistory : locationHistory;

  ({LocationLogEntry tip, int elapsed})? get replayHead {
    final hist = replayHistory;
    final n = hist.length;
    if (n == 0) return null;
    if (n == 1) return (tip: hist.first, elapsed: 1);

    final t0 = hist.first.timestamp.millisecondsSinceEpoch;
    final t1 = hist.last.timestamp.millisecondsSinceEpoch;
    final span = (t1 - t0) <= 0 ? 1 : (t1 - t0);
    final p = replayProgress.clamp(0.0, 1.0);
    final tNow = t0 + (p * span).round();

    int lo;
    if (tNow <= t0) {
      lo = 0;
    } else if (tNow >= t1) {
      lo = n - 2;
    } else {
      int a = 0, b = n - 1;
      while (a < b) {
        final mid = (a + b + 1) >> 1;
        if (hist[mid].timestamp.millisecondsSinceEpoch <= tNow) {
          a = mid;
        } else {
          b = mid - 1;
        }
      }
      lo = a;
    }

    final p0 = hist[lo];
    final p1 = hist[(lo + 1).clamp(0, n - 1)];
    final aMs = p0.timestamp.millisecondsSinceEpoch;
    final bMs = p1.timestamp.millisecondsSinceEpoch;
    final segSpan = bMs - aMs;
    final frac = segSpan > 0 ? ((tNow - aMs) / segSpan).clamp(0.0, 1.0) : 0.0;

    final tip = LocationLogEntry(
      lat: p0.lat + (p1.lat - p0.lat) * frac,
      lng: p0.lng + (p1.lng - p0.lng) * frac,
      heading: _segHeading(p0, p1),
      speed: p0.speed + (p1.speed - p0.speed) * frac,
      timestamp: DateTime.fromMillisecondsSinceEpoch(tNow),
    );
    return (tip: tip, elapsed: lo + 1);
  }

  static double _segHeading(LocationLogEntry a, LocationLogEntry b) {
    final moved =
        (a.lat - b.lat).abs() > 1e-7 || (a.lng - b.lng).abs() > 1e-7;
    if (!moved) return a.heading;
    const toRad = math.pi / 180;
    final phi1 = a.lat * toRad, phi2 = b.lat * toRad;
    final dLng = (b.lng - a.lng) * toRad;
    final y = math.sin(dLng) * math.cos(phi2);
    final x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  List<LocationLogEntry> get visibleTrail {
    if (mode == RideTrackingMode.live) return liveTrail;
    final hist = replayHistory;
    if (hist.isEmpty) return const [];
    final head = replayHead;
    if (head == null) return const [];
    final trail = hist.sublist(0, head.elapsed.clamp(0, hist.length));
    trail.add(head.tip);
    return trail;
  }

  double? get mapDriverLat {
    if (mode == RideTrackingMode.live) return liveDriverLat;
    return replayHead?.tip.lat;
  }

  double? get mapDriverLng {
    if (mode == RideTrackingMode.live) return liveDriverLng;
    return replayHead?.tip.lng;
  }

  double? get mapDriverHeading {
    if (mode == RideTrackingMode.live) return liveDriverHeading;
    return replayHead?.tip.heading;
  }

  bool get replayDone => replayProgress >= 1.0;

  List<RouteStop> get relevantStops {
    if (ride == null || viewerUid == null) return ride?.stopOrder ?? [];

    final viewerStudentIds = students
        .where((s) => s.guardianIds.contains(viewerUid))
        .map((s) => s.studentId)
        .toSet();

    if (viewerStudentIds.isEmpty) return ride!.stopOrder;

    return ride!.stopOrder
        .where((stop) => stop.studentIds.any(viewerStudentIds.contains))
        .toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
  }

  List<LocationLogEntry> get slicedLocationHistory {
    if (locationHistory.isEmpty) return [];
    if (viewerUid == null || ride == null) return locationHistory;

    final viewerStudentIds = students
        .where((s) => s.guardianIds.contains(viewerUid))
        .map((s) => s.studentId)
        .toSet();

    if (viewerStudentIds.isEmpty) return locationHistory;

    final pickupStop = ride!.stopOrder.firstWhereOrNull(
      (stop) =>
          stop.type == StopType.pickup &&
          stop.studentIds.any(viewerStudentIds.contains),
    );

    final dropoffStop = ride!.stopOrder.firstWhereOrNull(
      (stop) =>
          stop.type == StopType.dropoff &&
          stop.studentIds.any(viewerStudentIds.contains),
    );

    final windowStart = pickupStop?.completedAt;
    final windowEnd = dropoffStop?.completedAt;

    if (windowStart == null && windowEnd == null) return locationHistory;

    final sliced = locationHistory.where((e) {
      if (windowStart != null && e.timestamp.isBefore(windowStart)) {
        return false;
      }
      if (windowEnd != null && e.timestamp.isAfter(windowEnd)) return false;
      return true;
    }).toList();

    // Fail-safe: if the pickup/drop-off window excludes everything (missing or
    // skewed completedAt timestamps), replay the full ride rather than a blank
    // map — this restores the pre-slicing behaviour that always worked.
    return sliced.isEmpty ? locationHistory : sliced;
  }

  RideTrackingState copyWith({
    RideTrackingStatus? status,
    RideTrackingMode? mode,
    Ride? ride,
    List<RideStudent>? students,
    String? viewerUid,
    double? liveDriverLat,
    double? liveDriverLng,
    double? liveDriverHeading,
    List<LocationLogEntry>? liveTrail,
    List<LocationLogEntry>? locationHistory,
    ReplayStatus? replayStatus,
    double? replayProgress,
    double? replaySpeed,
    bool? cameraLockedToDriver,
    String? errorMessage,
  }) {
    return RideTrackingState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      ride: ride ?? this.ride,
      students: students ?? this.students,
      viewerUid: viewerUid ?? this.viewerUid,
      liveDriverLat: liveDriverLat ?? this.liveDriverLat,
      liveDriverLng: liveDriverLng ?? this.liveDriverLng,
      liveDriverHeading: liveDriverHeading ?? this.liveDriverHeading,
      liveTrail: liveTrail ?? this.liveTrail,
      locationHistory: locationHistory ?? this.locationHistory,
      replayStatus: replayStatus ?? this.replayStatus,
      replayProgress: replayProgress ?? this.replayProgress,
      replaySpeed: replaySpeed ?? this.replaySpeed,
      cameraLockedToDriver: cameraLockedToDriver ?? this.cameraLockedToDriver,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        mode,
        ride,
        students,
        viewerUid,
        liveDriverLat,
        liveDriverLng,
        liveDriverHeading,
        liveTrail,
        locationHistory,
        replayStatus,
        replayProgress,
        replaySpeed,
        cameraLockedToDriver,
        errorMessage,
      ];
}
