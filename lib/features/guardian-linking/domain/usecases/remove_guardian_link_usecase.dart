import '../repositories/i_guardian_linking_repository.dart';

class RemoveGuardianLinkUseCase {
  final IGuardianLinkingRepository repository;

  RemoveGuardianLinkUseCase(this.repository);

  Future<void> execute({
    required String studentId,
    required String parentId,
  }) async {
    return await repository.removeGuardianLink(
      studentId: studentId,
      parentId: parentId,
    );
  }
}
