import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/repositories/i_guardian_linking_repository.dart';
import '../datasources/guardian_linking_remote_ds.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';

class GuardianLinkingRepositoryImpl implements IGuardianLinkingRepository {
  final IGuardianLinkingRemoteDataSource remoteDataSource;

  GuardianLinkingRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Student> searchStudentByCode(String studentCode) async {
    try {
      final studentModel = await remoteDataSource.searchStudentByCode(
        studentCode,
      );
      return studentModel; 
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> requestGuardianLink({
    required String studentId,
    required String studentName, 
    required String studentCode, 
    required String studentClass, 
    required String parentId,
    required String parentName,
  }) async {
    try {

      await remoteDataSource.createGuardianLinkDoc(
        studentId: studentId,
        studentName: studentName,
        studentCode: studentCode,
        studentClass: studentClass,
        parentId: parentId,
        parentName: parentName,
      );
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> removeGuardianLink({
    required String studentId,
    required String parentId,
  }) async {
    try {
      await remoteDataSource.deleteGuardianLinkDoc(
        studentId: studentId,
        parentId: parentId,
      );
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Stream<List<GuardianLink>> streamLinkedStudents(String parentId) {
    return remoteDataSource.watchLinkedStudents(parentId).map((modelsList) {
      return modelsList.map((model) => model).toList();
    });
  }
}
