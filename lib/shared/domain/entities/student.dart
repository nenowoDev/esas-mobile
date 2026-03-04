import 'package:equatable/equatable.dart';
import 'address_profile.dart';

class Student extends Equatable {
  final String id;
  final String studentCode;
  final String name;
  final String studentClass; 

  final String? activeRideId;

  final DateTime createdAt;
  final String createdBy;

  final List<AddressProfile> availableAddresses;

  const Student({
    required this.id,
    required this.studentCode,
    required this.name,
    required this.studentClass,
    this.activeRideId,
    required this.createdAt,
    required this.createdBy,
    this.availableAddresses = const [],
  });

  @override
  List<Object?> get props => [
    id,
    studentCode,
    name,
    studentClass,
    activeRideId,
    createdAt,
    createdBy,
    availableAddresses,
  ];
}
