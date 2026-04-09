import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';

import '../repositories/i_guardian_linking_repository.dart';

class GetLinkedStudentsStreamUseCase {
  final IGuardianLinkingRepository repository;

  GetLinkedStudentsStreamUseCase(this.repository);

  Stream<List<GuardianLink>> execute(String parentId) {
    return repository.streamLinkedStudents(parentId);
  }
}
