import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/booking_wizard_repository.dart';

class GetPricePerKm {
  final BookingWizardRepository repository;

  const GetPricePerKm(this.repository);

  Future<Either<Failure, double>> call() => repository.getPricePerKm();
}
