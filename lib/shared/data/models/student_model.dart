import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/student.dart';
import 'address_profile_model.dart';

class StudentModel extends Student {
  const StudentModel({
    required super.id,
    required super.studentCode,
    required super.name,
    required super.studentClass,
    super.activeRideId,
    required super.createdAt,
    required super.createdBy,
    super.availableAddresses,
  });

  factory StudentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudentModel(
      id: doc.id,
      studentCode: data['studentCode'] as String,
      name: data['name'] as String,
      studentClass: data['class'] as String,
      activeRideId: data['activeRideId'] as String?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      createdBy: data['createdBy'] as String,
      availableAddresses: data['availableAddresses'] != null
          ? (data['availableAddresses'] as List<dynamic>)
                .map(
                  (e) => AddressProfileModel.fromMap(e as Map<String, dynamic>),
                )
                .toList()
          : const [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'studentCode': studentCode,
      'name': name,
      'class': studentClass,
      'activeRideId': activeRideId,
      'createdAt': Timestamp.fromDate(createdAt),
      'createdBy': createdBy,
      'availableAddresses': availableAddresses
          .map(
            (e) => AddressProfileModel(
              id: e.id,
              parentId: e.parentId,
              label: e.label,
              fullAddress: e.fullAddress,
              location: e.location,
            ).toMap(),
          )
          .toList(),
    };
  }
}
