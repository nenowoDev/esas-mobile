import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/complaint.dart';
import 'parent_snapshot_model.dart';
import 'driver_snapshot_model.dart';

class ComplaintModel extends Complaint {
  const ComplaintModel({
    required super.id,
    required super.parentId,
    required super.driverId,
    required super.rideId,
    required super.parentSnapshot,
    required super.driverSnapshot,
    required super.subject,
    required super.description,
    required super.status,
    required super.createdAt,
  });

  factory ComplaintModel.fromEntity(Complaint c) {
    return ComplaintModel(
      id: c.id,
      parentId: c.parentId,
      driverId: c.driverId,
      rideId: c.rideId,
      parentSnapshot: c.parentSnapshot,
      driverSnapshot: c.driverSnapshot,
      subject: c.subject,
      description: c.description,
      status: c.status,
      createdAt: c.createdAt,
    );
  }

  factory ComplaintModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ComplaintModel(
      id: doc.id,
      parentId: data['parentId'] as String,
      driverId: data['driverId'] as String,
      rideId: data['rideId'] as String,
      parentSnapshot: ParentSnapshotModel.fromMap(
        data['parentSnapshot'] as Map<String, dynamic>,
      ),
      driverSnapshot: DriverSnapshotModel.fromMap(
        data['driverSnapshot'] as Map<String, dynamic>,
      ),
      subject: data['subject'] as String,
      description: data['description'] as String,
      status: ComplaintStatus.values.byName(data['status'] as String),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'parentId': parentId,
      'driverId': driverId,
      'rideId': rideId,
      'parentSnapshot': ParentSnapshotModel.toMap(parentSnapshot),
      'driverSnapshot': DriverSnapshotModel.toMap(driverSnapshot),
      'subject': subject,
      'description': description,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
