import 'package:equatable/equatable.dart';
import 'address_profile.dart';
import 'location.dart';

enum UserRole { admin, driver, guardian }

enum GuardianRole { parent, teacher }

enum UserStatus { pending, approved, suspended }

class User extends Equatable {
  final String id;
  final UserRole role;
  final GuardianRole? guardianRole;
  final UserStatus status;
  final String displayName;
  final String email;
  final String phone;
  final DateTime createdAt;

  final VehicleInfo? vehicleInfo;
  final bool? isAvailable;
  final String? activeRideId;
  final Location? currentLocation;

  final AddressProfile? savedHomeAddress;

  const User({
    required this.id,
    required this.role,
    this.guardianRole,
    required this.status,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.createdAt,
    this.vehicleInfo,
    this.isAvailable,
    this.activeRideId,
    this.currentLocation,
    this.savedHomeAddress,
  });

  @override
  List<Object?> get props => [
    id,
    role,
    guardianRole,
    status,
    displayName,
    email,
    phone,
    createdAt,
    vehicleInfo,
    isAvailable,
    activeRideId,
    currentLocation,
    savedHomeAddress,
  ];
}

class VehicleInfo extends Equatable {
  final String vehicleNo;
  final String model;
  final String color;
  final int seatCapacity;

  const VehicleInfo({
    required this.vehicleNo,
    required this.model,
    required this.color,
    required this.seatCapacity
  });

  @override
  List<Object?> get props => [vehicleNo, model, color, seatCapacity];
}
