import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../shared/data/models/complaint_model.dart';
import '../../../../shared/domain/entities/complaint.dart';

abstract class ComplaintRemoteDataSource {
  Future<void> submitComplaint(Complaint complaint);
  Stream<List<Complaint>> watchMyComplaints(String parentId);
}

class ComplaintRemoteDataSourceImpl implements ComplaintRemoteDataSource {
  final FirebaseFirestore firestore;

  ComplaintRemoteDataSourceImpl({required this.firestore});

  @override
  Future<void> submitComplaint(Complaint complaint) async {
    await firestore
        .collection('complaints')
        .add(ComplaintModel.fromEntity(complaint).toFirestore());
  }

  @override
  Stream<List<Complaint>> watchMyComplaints(String parentId) {
    return firestore
        .collection('complaints')
        .where('parentId', isEqualTo: parentId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => ComplaintModel.fromFirestore(d))
          .cast<Complaint>()
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }
}
