import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/booking_wizard_repository.dart';

class GetSchoolLocation {
  final BookingWizardRepository repository;

  const GetSchoolLocation(this.repository);

  Future<Either<Failure, Location>> call() async {
    return repository.getSchoolLocation();
  }
}
