import 'package:esas_mobile/shared/domain/entities/student.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/booking_wizard_repository.dart';

class GetStudentGuardians {
  final BookingWizardRepository repository;

  const GetStudentGuardians(this.repository);

  Future<Either<Failure, List<User>>> call({required Student student}) async {
    return repository.getStudentGuardians(student: student);
  }
}
