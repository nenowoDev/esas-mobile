import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';

import 'package:esas_mobile/shared/domain/entities/student.dart';

abstract class IGuardianLinkingRepository {
  Future<Student> searchStudentByCode(String studentCode);

  Future<void> requestGuardianLink({
    required String studentId,
    required String studentName, 
    required String studentCode, 
    required String studentClass, 
    required String parentId,
    required String parentName,
  });

  Future<void> removeGuardianLink({
    required String studentId,
    required String parentId,
  });

  Stream<List<GuardianLink>> streamLinkedStudents(String parentId);
}
