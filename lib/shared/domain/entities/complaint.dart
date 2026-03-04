import 'package:equatable/equatable.dart';
import './driver_snapshot.dart';
import './parent_snapshot.dart';

enum ComplaintStatus { open, resolved }

class Complaint extends Equatable {
  final String id;
  final String parentId;
  final String driverId;
  final String rideId;
  final ParentSnapshot parentSnapshot;
  final DriverSnapshot driverSnapshot;
  final String subject;
  final String description;
  final ComplaintStatus status;
  final DateTime createdAt;

  const Complaint({
    required this.id,
    required this.parentId,
    required this.driverId,
    required this.rideId,
    required this.parentSnapshot,
    required this.driverSnapshot,
    required this.subject,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    parentId,
    driverId,
    rideId,
    parentSnapshot,
    driverSnapshot,
    subject,
    description,
    status,
    createdAt,
  ];
}
