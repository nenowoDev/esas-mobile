import '../repositories/i_guardian_linking_repository.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';

class SearchStudentByCodeUseCase {
  final IGuardianLinkingRepository repository;

  SearchStudentByCodeUseCase(this.repository);

  Future<Student> execute(String studentCode) async {
    if (studentCode.trim().isEmpty) {
      throw const FormatException('Student tracking code cannot be empty.');
    }
    return await repository.searchStudentByCode(studentCode.trim());
  }
}
