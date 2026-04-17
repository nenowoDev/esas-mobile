import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failure.dart';
import 'package:esas_mobile/shared/data/models/student_model.dart';
import 'package:esas_mobile/shared/data/models/user_model.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../domain/repositories/booking_wizard_repository.dart';
import '../datasources/booking_wizard_remote_data_source.dart';

class BookingWizardRepositoryImpl implements BookingWizardRepository {
  final BookingWizardRemoteDataSource remoteDataSource;

  BookingWizardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<Student>>> getLinkedChildren() async {
    try {
      final models = await remoteDataSource.fetchLinkedChildren();
      return Either.right(models);
    } catch (e) {
      return Either.left(
        ServerFailure('Failed to look up registered children accounts: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, List<Student>>> getAllStudentsRoster() async {
    try {
      final models = await remoteDataSource.fetchAllGlobalStudents();
      return Either.right(models);
    } catch (e) {
      return Either.left(
        ServerFailure('Failed to query system wide student directories: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, List<User>>> getAvailableDrivers() async {
    try {
      final models = await remoteDataSource.fetchAvailableDrivers();
      return Either.right(models);
    } catch (e) {
      return Either.left(
        ServerFailure('Failed to identify online vehicle profiles: $e'),
      );
    }
  }

  @override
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
  }) async {
    try {
      final driverModel = driver as UserModel;
      final studentModel = student as StudentModel;
      final List<UserModel> guardianModels = guardians
          .cast<UserModel>()
          .toList();

      await remoteDataSource.submitSeatRequest(
        driver: driverModel,
        student: studentModel,
        pickupType: pickupType,
        pickupLocation: pickupLocation,
        dropOffLocation: dropOffLocation,
        guardians: guardianModels,
        calculatedFare: calculatedFare,
        routeStopType: routeStopType,
        distanceInKm: distanceInKm,
        dropOffAddress: dropOffAddress,
        pickupAddress: pickupAddress,
      );
      return Either.right(null);
    } catch (e) {
      return Either.left(
        ServerFailure(e.toString().replaceAll('Exception: ', '')),
      );
    }
  }

  @override
  Future<Either<Failure, Location>> getSchoolLocation() async {
    try {
      final models = await remoteDataSource.getSchoolLocation();
      return Either.right(models);
    } catch (e) {
      return Either.left(
        ServerFailure(e.toString().replaceAll('Exceptions: ', '')),
      );
    }
  }

  @override
  Future<Either<Failure, String>> getSchoolAddress() async {
    try {
      final address = await remoteDataSource.getSchoolAddress();
      return Either.right(address);
    } catch (e) {
      return Either.left(
        ServerFailure(e.toString().replaceAll('Exception: ', '')),
      );
    }
  }

  @override
  Future<Either<Failure, double>> getPricePerKm() async {
    try {
      final price = await remoteDataSource.getPricePerKm();
      return Either.right(price);
    } catch (e) {
      return Either.left(
        ServerFailure(e.toString().replaceAll('Exception: ', '')),
      );
    }
  }

  @override
  Future<Either<Failure, List<User>>> getStudentGuardians({
    required Student student,
  }) async {
    final studentModel = student as StudentModel;
    try {
      final models = await remoteDataSource.getStudentGuardians(
        student: studentModel,
      );
      return Either.right(models);
    } catch (e) {
      return Either.left(
        ServerFailure(e.toString().replaceAll('Exceptions: ', '')),
      );
    }
  }
}
