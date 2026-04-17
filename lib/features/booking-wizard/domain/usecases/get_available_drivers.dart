import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../repositories/booking_wizard_repository.dart';

class GetAvailableDrivers {
  final BookingWizardRepository repository;

  const GetAvailableDrivers(this.repository);

  Future<Either<Failure, List<User>>> call() async {
    return repository.getAvailableDrivers();
  }
}
