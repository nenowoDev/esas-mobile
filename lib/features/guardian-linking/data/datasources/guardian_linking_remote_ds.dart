import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/shared/data/models/guardian_link_model.dart';
import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';
import 'package:esas_mobile/shared/domain/entities/parent_snapshot.dart';
import 'package:esas_mobile/shared/domain/entities/student_snapshot.dart';
import 'package:esas_mobile/shared/data/models/student_model.dart';

abstract class IGuardianLinkingRemoteDataSource {
  Future<StudentModel> searchStudentByCode(String studentCode);
  Future<void> createGuardianLinkDoc({
    required String studentId,
    required String studentName,
    required String studentCode,
    required String studentClass,
    required String parentId,
    required String parentName,
  });
  Future<void> deleteGuardianLinkDoc({
    required String studentId,
    required String parentId,
  });
  Stream<List<GuardianLink>> watchLinkedStudents(String parentId);
}

class GuardianLinkingRemoteDataSourceImpl
    implements IGuardianLinkingRemoteDataSource {
  final FirebaseFirestore firestore;

  GuardianLinkingRemoteDataSourceImpl({required this.firestore});

  @override
  Future<StudentModel> searchStudentByCode(String studentCode) async {
    final querySnapshot = await firestore
        .collection('students')
        .where('studentCode', isEqualTo: studentCode)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'No student found matching code: $studentCode',
      );
    }

    return StudentModel.fromFirestore(querySnapshot.docs.first);
  }

  @override
  Future<void> createGuardianLinkDoc({
    required String studentId,
    required String studentName,
    required String studentCode,
    required String studentClass,
    required String parentId,
    required String parentName,
  }) async {
    final targetDocRef = firestore
        .collection('students')
        .doc(studentId)
        .collection('guardianLinks')
        .doc(parentId);

    final linkModel = GuardianLinkModel(
      parentId: parentId,
      studentId: studentId,
      status: LinkStatus.pending,
      addresses: const [],
      requestedAt: DateTime.now(),
      parentSnapshot: ParentSnapshot(name: parentName),
      studentSnapshot: StudentSnapshot(
        name: studentName,
        studentCode: studentCode,
      ),
    );

    await targetDocRef.set(linkModel.toFirestore(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteGuardianLinkDoc({
    required String studentId,
    required String parentId,
  }) async {
    await firestore
        .collection('students')
        .doc(studentId)
        .collection('guardianLinks')
        .doc(parentId)
        .delete();
  }

  @override
  Stream<List<GuardianLinkModel>> watchLinkedStudents(String parentId) {
    return firestore
        .collectionGroup('guardianLinks')
        .where('parentId', isEqualTo: parentId)
        .snapshots()
        .map((groupSnapshot) {
          if (groupSnapshot.docs.isEmpty) return [];

          return groupSnapshot.docs.map((linkDoc) {
            return GuardianLinkModel.fromFirestore(linkDoc);
          }).toList();
        });
  }
}
