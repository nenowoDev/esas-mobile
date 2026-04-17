import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart';

abstract class BookingWizardRepository {
  Future<Either<Failure, List<Student>>> getLinkedChildren();

  Future<Either<Failure, List<Student>>> getAllStudentsRoster();

  Future<Either<Failure, List<User>>> getAvailableDrivers();

  Future<Either<Failure, void>> requestRideSeat({
    required User driver,
    required Student student,
    required String pickupType,
    required Location pickupLocation,
    required Location dropOffLocation,
    required String pickupAddress,
    required String dropOffAddress,
    required double distanceInKm,
    required List<User> guardians,
    required double calculatedFare,
    required TripDirection routeStopType,
  });

  Future<Either<Failure, Location>> getSchoolLocation();

  Future<Either<Failure, String>> getSchoolAddress();

  Future<Either<Failure, double>> getPricePerKm();

  Future<Either<Failure, List<User>>> getStudentGuardians({
    required Student student,
  });
}
