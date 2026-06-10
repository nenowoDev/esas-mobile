import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/booking_wizard_repository.dart';

class GetSchoolAddress {
  final BookingWizardRepository repository;

  const GetSchoolAddress(this.repository);

  Future<Either<Failure, String>> call() async {
    return repository.getSchoolAddress();
  }
}
