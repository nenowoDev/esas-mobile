import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import '../repositories/dashboard_repository.dart';

class ToggleDriverAvailability {
  final DashboardRepository repository;

  const ToggleDriverAvailability(this.repository);

  Future<Either<Failure, bool>> call({required bool isAvailable}) async {
    return repository.toggleDriverAvailability(isAvailable: isAvailable);
  }
}
