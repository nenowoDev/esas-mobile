import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';
import '../repositories/booking_wizard_repository.dart';

class GetLinkedChildren {
  final BookingWizardRepository repository;

  const GetLinkedChildren(this.repository);

  Future<Either<Failure, List<Student>>> call() async {
    return repository.getLinkedChildren();
  }
}
