import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/shared/data/models/app_config_model.dart';
import 'package:esas_mobile/shared/data/models/ride_model.dart';
import 'package:esas_mobile/shared/data/models/ride_student_model.dart';
import 'package:esas_mobile/shared/domain/entities/driver_snapshot.dart';
import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:esas_mobile/shared/data/models/student_model.dart';
import 'package:esas_mobile/shared/data/models/user_model.dart';
import 'package:esas_mobile/shared/domain/entities/student_snapshot.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';

abstract class BookingWizardRemoteDataSource {
  Future<List<StudentModel>> fetchLinkedChildren();
  Future<List<StudentModel>> fetchAllGlobalStudents();
  Future<List<UserModel>> fetchAvailableDrivers();
  Future<void> submitSeatRequest({
    required UserModel driver,
    required StudentModel student,
    required String pickupType,
    required String pickupAddress,
    required String dropOffAddress,
    required double distanceInKm,
    required Location pickupLocation,
    required Location dropOffLocation,
    required List<UserModel> guardians,
    required double calculatedFare,
    required TripDirection routeStopType,
  });
  Future<Location> getSchoolLocation();

  Future<String> getSchoolAddress();

  Future<double> getPricePerKm();

  Future<List<UserModel>> getStudentGuardians({required StudentModel student});
}

class BookingWizardRemoteDataSourceImpl
    implements BookingWizardRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  BookingWizardRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  @override
  Future<List<StudentModel>> fetchLinkedChildren() async {
    final currentUserId = _firebaseAuth.currentUser?.uid;
    if (currentUserId == null) {
      throw Exception('Authentication session required.');
    }

    final snapshot = await _firestore
        .collectionGroup('guardianLinks')
        .where('parentId', isEqualTo: currentUserId)
        .where('status', isEqualTo: LinkStatus.approved.name)
        .get();

    if (snapshot.docs.isEmpty) return [];

    final studentRefs = snapshot.docs
        .map((doc) => doc.reference.parent.parent)
        .whereType<DocumentReference<Map<String, dynamic>>>()
        .toSet();

    final studentFutures = studentRefs.map((ref) => ref.get());
    final studentSnapshots = await Future.wait(studentFutures);

    return studentSnapshots
        .where((snap) => snap.exists)
        .map((snap) => StudentModel.fromFirestore(snap))
        .toList();
  }

  @override
  Future<List<StudentModel>> fetchAllGlobalStudents() async {
    final snapshot = await _firestore.collection('students').get();
    return snapshot.docs.map((doc) => StudentModel.fromFirestore(doc)).toList();
  }

  @override
  Future<List<UserModel>> fetchAvailableDrivers() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', isEqualTo: UserRole.driver.name)
        .where('isAvailable', isEqualTo: true)
        .get();

    final drivers =
        snapshot.docs.map((d) => UserModel.fromFirestore(d)).toList();

    final keep = await Future.wait(
      drivers.map((driver) async {
        final id = driver.activeRideId;
        if (id == null || id.isEmpty) return true;
        final rideDoc = await _firestore.collection('rides').doc(id).get();
        final status = rideDoc.data()?['rideStatus'] as String?;
        return status != RideStatus.full.name;
      }),
    );

    final validDrivers = <UserModel>[];
    for (var i = 0; i < drivers.length; i++) {
      if (keep[i]) validDrivers.add(drivers[i]);
    }
    return validDrivers;
  }

  @override
  Future<void> submitSeatRequest({
    required UserModel driver,
    required StudentModel student,
    required String pickupType,
    required Location pickupLocation,
    required Location dropOffLocation,
    required String pickupAddress,
    required String dropOffAddress,
    required double distanceInKm,
    required List<UserModel> guardians,
    required double calculatedFare,
    required TripDirection routeStopType,
  }) async {
    final currentUserId = _firebaseAuth.currentUser?.uid;
    if (currentUserId == null) {
      throw Exception('Session token missing or expired.');
    }

    final driverDocRef = _firestore.collection('users').doc(driver.id);
    final String secureOtp = (100000 + Random().nextInt(900000)).toString();

    await _firestore.runTransaction((transaction) async {
      final driverSnap = await transaction.get(driverDocRef);
      final activeRideId = driverSnap.data()?['activeRideId'] as String?;
      final maxCapacity = driver.vehicleInfo?.seatCapacity ?? 4;

      StudentSnapshot sSnapshot = StudentSnapshot(
        studentCode: student.studentCode,
        name: student.name,
      );

      RidePayment sPayment = RidePayment(
        amount: calculatedFare,
        status: PaymentStatus.pending,
        paymentTime: null,
      );

      final List<String> guardianIds = guardians
          .map((model) => model.id)
          .toList();

      RideStudentModel rideStudentPayload = RideStudentModel(
        studentId: student.id,
        guardianIds: guardianIds,
        studentSnapshot: sSnapshot,
        studentStatus: StudentRideStatus.pending,
        otpCode: secureOtp,
        pickupLocation: pickupLocation,
        dropOffLocation: dropOffLocation,
        payment: sPayment,
        tripDirection: routeStopType,
        distanceInKm: distanceInKm,
        dropOffAddress: dropOffAddress,
        pickupAddress: pickupAddress
      );

      if (activeRideId == null || activeRideId.isEmpty) {
        final newRideRef = _firestore.collection('rides').doc();

        final DriverSnapshot driverSnapshotPayload = DriverSnapshot(
          displayName: driver.displayName,
          email: driver.email,
          phone: driver.phone,
          vehicleInfo:
              driver.vehicleInfo ??
              const VehicleInfo(
                vehicleNo: 'N/A',
                model: 'Unknown',
                color: 'Unknown',
                seatCapacity: 4,
              ),
        );

        final ridePayload = RideModel(
          id: newRideRef.id,
          driverId: driver.id,
          driverSnapshot: driverSnapshotPayload,
          rideStatus: RideStatus.pending,
          currentLocation:
              driver.currentLocation ??
              const Location(latitude: 0.0, longitude: 0.0),
          currentHeading: 0.0,
          youtubeUrl: null,
          stopOrder: const [],
          createdAt: DateTime.now(),
        );

        final ridePayloadfirestoreData = ridePayload.toFirestore();

        ridePayloadfirestoreData['createdAt'] = FieldValue.serverTimestamp();

        transaction.set(newRideRef, ridePayloadfirestoreData);
        transaction.update(driverDocRef, {'activeRideId': newRideRef.id});

        transaction.update(_firestore.collection('students').doc(student.id), {
          'activeRideId': newRideRef.id,
        });

        transaction.set(
          newRideRef.collection('rideStudents').doc(student.id),
          rideStudentPayload.toFirestore(),
        );
        return;
      }

      final rideDocRef = _firestore.collection('rides').doc(activeRideId);
      final rideSnap = await transaction.get(rideDocRef);

      if ((rideSnap.data()?['rideStatus'] as String?) == RideStatus.full.name) {
        throw Exception('Transaction Aborted: Vehicle pool is already full.');
      }

      final studentDocs = await rideDocRef.collection('rideStudents').get();
      final currentPassengerCount = studentDocs.docs.length;

      if (currentPassengerCount >= maxCapacity) {
        transaction.update(rideDocRef, {'rideStatus': RideStatus.full.name});
        throw Exception(
          'Transaction Aborted: Capacity threshold limit reached.',
        );
      }

      transaction.set(
        rideDocRef.collection('rideStudents').doc(student.id),
        rideStudentPayload.toFirestore(),
      );

      transaction.update(_firestore.collection('students').doc(student.id), {
        'activeRideId': activeRideId,
      });

    });
  }

  Future<AppConfigModel> _fetchAppConfig() async {
    final snapshot = await _firestore
        .collection('appConfig')
        .doc("default")
        .get();
    return AppConfigModel.fromFirestore(snapshot);
  }

  @override
  Future<Location> getSchoolLocation() async {
    final config = await _fetchAppConfig();
    return config.schoolLocation;
  }

  @override
  Future<String> getSchoolAddress() async {
    final config = await _fetchAppConfig();
    return config.schoolAddress;
  }

  @override
  Future<double> getPricePerKm() async {
    final config = await _fetchAppConfig();
    return config.pricePerKm;
  }

  @override
  Future<List<UserModel>> getStudentGuardians({
    required StudentModel student,
  }) async {
    final linksSnapshot = await _firestore
        .collection('students')
        .doc(student.id)
        .collection('guardianLinks')
        .where('status', isEqualTo: LinkStatus.approved.name)
        .get();

    final List<String> guardianIds = linksSnapshot.docs
        .map((doc) => doc.id)
        .toList();
    if (guardianIds.isEmpty) return [];

    final usersSnapshot = await _firestore
        .collection('users')
        .where(FieldPath.documentId, whereIn: guardianIds)
        .get();

    return usersSnapshot.docs
        .map((doc) => UserModel.fromFirestore(doc))
        .toList();
  }
}
