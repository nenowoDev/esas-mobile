import '../repositories/i_guardian_linking_repository.dart';

class RequestGuardianLinkUseCase {
  final IGuardianLinkingRepository repository;

  RequestGuardianLinkUseCase(this.repository);

  Future<void> execute({
    required String studentId,
    required String studentName,  
    required String studentCode,  
    required String studentClass, 
    required String parentId,
    required String parentName,
  }) async {
    return await repository.requestGuardianLink(
      studentId: studentId,
      studentName: studentName,
      studentCode: studentCode,
      studentClass: studentClass,
      parentId: parentId,
      parentName: parentName,
    );
  }
}
