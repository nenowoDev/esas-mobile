import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart';
import '../repositories/booking_wizard_repository.dart';

class RequestRideSeat {
  final BookingWizardRepository repository;

  const RequestRideSeat(this.repository);

  Future<Either<Failure, void>> call({
    required User driver,
    required Student student,
    required String pickupType,
    required Location pickupLocation,
    required Location dropOffLocation,
    required String pickupAddress,
    required String dropOffAddress,
    required double distanceInKm,
    required double calculatedFare,
    required TripDirection routeStopType,
  }) async {
    final guardiansResult = await repository.getStudentGuardians(
      student: student,
    );

    return guardiansResult.fold<Future<Either<Failure, void>>>(
      (failure) async => Left(failure),
      (guardiansList) async => repository.requestRideSeat(
        driver: driver,
        student: student,
        pickupType: pickupType,
        pickupLocation: pickupLocation,
        dropOffLocation: dropOffLocation,
        pickupAddress: pickupAddress,
        dropOffAddress: dropOffAddress,
        distanceInKm: distanceInKm,
        guardians: guardiansList,
        calculatedFare: calculatedFare,
        routeStopType: routeStopType,
      ),
    );
  }
}
