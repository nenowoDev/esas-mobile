import 'package:equatable/equatable.dart';
import 'package:esas_mobile/shared/domain/entities/driver_snapshot.dart';
import 'package:esas_mobile/shared/domain/entities/student_snapshot.dart';
import 'location.dart';

enum RideStatus { pending, open, full, completed }

enum StudentRideStatus {
  pending,
  accepted,
  rejected,
  pickedUp,
  droppedOff,
  cancelled,
}

enum PaymentStatus { pending, paid }

enum TripDirection { toSchool, fromSchool }

enum StopType { pickup, dropoff }

enum StopTarget {home, school}

class Ride extends Equatable {
  final String id;
  final String driverId;
  final DriverSnapshot driverSnapshot;
  final RideStatus rideStatus;

  final Location currentLocation;
  final double currentHeading;
  final String? youtubeUrl;

  final List<RouteStop> stopOrder;

  final DateTime createdAt;
  final DateTime? endedAt;

  const Ride({
    required this.id,
    required this.driverId,
    required this.driverSnapshot,
    required this.rideStatus,
    required this.currentLocation,
    required this.currentHeading,
    this.youtubeUrl,
    required this.stopOrder,
    required this.createdAt,
    this.endedAt,
  });

  @override
  List<Object?> get props => [
    id,
    driverId,
    driverSnapshot,
    rideStatus,
    currentLocation,
    currentHeading,
    youtubeUrl,
    stopOrder,
    createdAt,
    endedAt,
  ];
}

  class RideStudent extends Equatable {
    final String studentId;
    final List<String> guardianIds;
    final StudentSnapshot studentSnapshot;
    final StudentRideStatus studentStatus;
    final String otpCode;
    final DateTime? etaToStudent;
    final Location pickupLocation;
    final Location dropOffLocation;
    final String pickupAddress;
    final String dropOffAddress;
    final double distanceInKm;  
    final DateTime? pickupTime;
    final DateTime? dropOffTime;
    final RidePayment payment;
    final TripDirection tripDirection;

    const RideStudent({
      required this.studentId,
      required this.guardianIds,
      required this.studentSnapshot,
      required this.studentStatus,
      required this.otpCode,
      this.etaToStudent,
      required this.pickupLocation,
      required this.dropOffLocation,
      required this.pickupAddress,
      required this.dropOffAddress,
      required this.distanceInKm,
      this.pickupTime,
      this.dropOffTime,
      required this.payment,
      required this.tripDirection,
    });

  @override
  List<Object?> get props => [
    studentId,
    guardianIds,
    studentSnapshot,
    studentStatus,
    otpCode,
    etaToStudent,
    pickupLocation,
    dropOffLocation,
    distanceInKm,
    pickupTime,
    dropOffTime,
    payment,
    tripDirection,
    pickupAddress,
    dropOffAddress,
  ];
}

class RidePayment extends Equatable {
  final double amount;
  final PaymentStatus status;
  final DateTime? paymentTime;

  const RidePayment({
    required this.amount,
    required this.status,
    required this.paymentTime,
  });

  @override
  List<Object?> get props => [amount, status, paymentTime];
}

class LocationLog extends Equatable {
  final Location location;
  final double heading;
  final double speed;
  final DateTime logTimestamp;

  const LocationLog({
    required this.location,
    required this.heading,
    required this.speed,
    required this.logTimestamp,
  });

  @override
  List<Object?> get props => [location, heading, speed, logTimestamp];
}

class RouteStop extends Equatable {
  final List<String> studentIds;
  final StopType type;
  final String addressLabel;
  final Location location;
  final int sequenceOrder;
  final TripDirection tripDirection;
  final StopTarget stopTarget;

  final DateTime plannedArrivalTime;
  final DateTime?
  completedAt;

  const RouteStop({
    required this.studentIds,
    required this.type,
    required this.addressLabel,
    required this.location,
    required this.sequenceOrder,
    required this.plannedArrivalTime,
    required this.tripDirection,
    required this.stopTarget,
    this.completedAt,
  });

  bool get isCompleted => completedAt != null;

  @override
  List<Object?> get props => [
    studentIds,
    type,
    addressLabel,
    location,
    sequenceOrder,
    tripDirection,
    stopTarget,
    plannedArrivalTime,
    completedAt,
  ];
}
