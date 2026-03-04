import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/shared/data/models/student_snapshot_model.dart';
import '../../domain/entities/guardian_link.dart';
import 'parent_snapshot_model.dart';
import 'address_profile_model.dart';

class GuardianLinkModel extends GuardianLink {
  const GuardianLinkModel({
    required super.parentId,
    required super.studentId,
    required super.parentSnapshot, 
    required super.studentSnapshot,
    required super.status,
    required super.addresses,
    required super.requestedAt,
    super.approvedAt,
    super.approvedBy,
  });

factory GuardianLinkModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final derivedStudentId = doc.reference.parent.parent?.id ?? '';

    return GuardianLinkModel(
      parentId: doc.id,
      studentId: derivedStudentId,
      
      parentSnapshot: ParentSnapshotModel.fromMap(
        (data['guardianSnapshot'] ?? {}) as Map<String, dynamic>
      ),
      studentSnapshot: StudentSnapshotModel.fromMap(
        (data['studentSnapshot'] ?? {}) as Map<String, dynamic>
      ),
      
      status: LinkStatus.values.firstWhere(
        (e) => e.name == (data['status'] as String? ?? '').toLowerCase(),
        orElse: () => LinkStatus.pending,
      ),
      
      addresses: (data['addresses'] as List<dynamic>?)
              ?.map((e) => AddressProfileModel.fromMap(e as Map<String, dynamic>))
              .toList() ?? 
          const [],
          
      requestedAt: data['requestedAt'] != null 
          ? (data['requestedAt'] as Timestamp).toDate() 
          : DateTime.now(),
          
      approvedAt: (data['approvedAt'] as Timestamp?)?.toDate(),
      approvedBy: data['approvedBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'parentId' : parentId,
      'guardianSnapshot': ParentSnapshotModel.toMap(parentSnapshot),
      'studentSnapshot' : StudentSnapshotModel.toMap(studentSnapshot),
      'status': status.name,
      'addresses': addresses.map((e) => AddressProfileModel(
            id: e.id,
            parentId: e.parentId,
            label: e.label,
            fullAddress: e.fullAddress,
            location: e.location,
          ).toMap()).toList(),
      'requestedAt': Timestamp.fromDate(requestedAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'approvedBy': approvedBy,
    };
  }
}
