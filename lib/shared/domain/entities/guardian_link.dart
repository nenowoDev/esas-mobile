import 'package:equatable/equatable.dart';
import 'package:esas_mobile/shared/domain/entities/parent_snapshot.dart';
import 'package:esas_mobile/shared/domain/entities/student_snapshot.dart';
import 'address_profile.dart';

enum LinkStatus { pending, approved, rejected }

class GuardianLink extends Equatable {
  final String parentId;
  final String studentId; 
  final ParentSnapshot parentSnapshot;
  final StudentSnapshot studentSnapshot;
  final LinkStatus status;
  final List<AddressProfile> addresses;

  final DateTime requestedAt;
  final DateTime? approvedAt;
  final String? approvedBy;

  const GuardianLink({
    required this.parentId,
    required this.studentId,
    required this.parentSnapshot,
    required this.studentSnapshot,
    required this.status,
    required this.addresses,
    required this.requestedAt,
    this.approvedAt,
    this.approvedBy,
  });

  @override
  List<Object?> get props => [
    parentId,
    studentId,
    parentSnapshot,
    studentSnapshot,
    status,
    addresses,
    requestedAt,
    approvedAt,
    approvedBy,
  ];
}
