import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/features/ride_management/domain/repositories/i_ride_history_repository.dart';
import 'package:esas_mobile/shared/data/models/location_log_model.dart';
import 'package:esas_mobile/shared/data/models/ride_model.dart';
import 'package:esas_mobile/shared/data/models/ride_student_model.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:esas_mobile/shared/domain/entities/student_snapshot.dart';

const bool kCensorOtherStudents = true;

abstract class RideHistoryRemoteDataSource {
  Future<RideHistoryPage> fetchRides({
    required String uid,
    required HistoryQueryRole role,
    required RideHistoryFilter filter,
    required int pageSize,
    DocumentSnapshot? cursor,
  });

  Stream<RideModel> watchRide(String rideId);

  Future<List<LocationLogEntry>> fetchLocationHistory(String rideId);

  Future<List<RideStudentModel>> fetchRideStudents({
    required String rideId,
    required String viewerUid,
    required bool censorOthers,
  });
}

class RideHistoryRemoteDataSourceImpl implements RideHistoryRemoteDataSource {
  final FirebaseFirestore firestore;

  RideHistoryRemoteDataSourceImpl({required this.firestore});

  CollectionReference get _rides => firestore.collection('rides');
  CollectionReference _rideStudents(String id) =>
      _rides.doc(id).collection('rideStudents');
  CollectionReference _locationLogs(String id) =>
      _rides.doc(id).collection('locationLogs');

  @override
  Future<RideHistoryPage> fetchRides({
    required String uid,
    required HistoryQueryRole role,
    required RideHistoryFilter filter,
    required int pageSize,
    DocumentSnapshot? cursor,
  }) async {
    return role == HistoryQueryRole.driver
        ? _fetchDriverRides(uid: uid, filter: filter, pageSize: pageSize, cursor: cursor)
        : _fetchGuardianRides(uid: uid, filter: filter, pageSize: pageSize, cursor: cursor);
  }

  Future<RideHistoryPage> _fetchDriverRides({
    required String uid,
    required RideHistoryFilter filter,
    required int pageSize,
    DocumentSnapshot? cursor,
  }) async {
    final snap = await _rides.where('driverId', isEqualTo: uid).get();

    final rides = snap.docs
        .map((d) => RideModel.fromFirestore(d))
        .where((r) => _passesClientFilter(r, filter))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return RideHistoryPage(
      rides: rides,
      lastDocument: null,
      hasMore: false,
    );
  }

  Future<RideHistoryPage> _fetchGuardianRides({
    required String uid,
    required RideHistoryFilter filter,
    required int pageSize,
    DocumentSnapshot? cursor,
  }) async {
    final studentSnap = await firestore
        .collectionGroup('rideStudents')
        .where('guardianIds', arrayContains: uid)
        .get();

    if (studentSnap.docs.isEmpty) {
      return const RideHistoryPage(rides: [], lastDocument: null, hasMore: false, guardianOffset: 0);
    }

    final rideIds = studentSnap.docs
        .map((d) => d.reference.parent.parent!.id)
        .toSet()
        .toList();

    final allRides = <Ride>[];
    for (var i = 0; i < rideIds.length; i += 10) {
      final chunk = rideIds.sublist(i, (i + 10).clamp(0, rideIds.length));
      final rideSnap =
          await _rides.where(FieldPath.documentId, whereIn: chunk).get();
      allRides.addAll(rideSnap.docs.map((d) => RideModel.fromFirestore(d)));
    }

    final filtered = allRides
        .where((r) => _passesClientFilter(r, filter))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return RideHistoryPage(
      rides: filtered,
      lastDocument: null,
      hasMore: false,
      guardianOffset: filtered.length,
    );
  }

  bool _passesClientFilter(Ride ride, RideHistoryFilter f) {
    if (f.status != null && ride.rideStatus != f.status) return false;
    if (f.fromDate != null && ride.createdAt.isBefore(f.fromDate!)) return false;
    if (f.toDate != null) {
      final endOfDay = DateTime(
        f.toDate!.year,
        f.toDate!.month,
        f.toDate!.day,
        23,
        59,
        59,
        999,
      );
      if (ride.createdAt.isAfter(endOfDay)) return false;
    }
    return true;
  }

  @override
  Stream<RideModel> watchRide(String rideId) {
    return _rides.doc(rideId).snapshots().map((snap) {
      if (!snap.exists) throw Exception('Ride not found: $rideId');
      return RideModel.fromFirestore(snap);
    });
  }

  @override
  Future<List<LocationLogEntry>> fetchLocationHistory(String rideId) async {
    final snap = await _locationLogs(rideId).get();
    if (snap.docs.isEmpty) return [];

    final segmentDocs = <DocumentSnapshot>[];
    final entries = <LocationLogEntry>[];

    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['entries'] != null) {
        segmentDocs.add(doc);
      } else if (data['location'] != null) {
        final flat = LocationLogEntryModel.fromFirestore(doc);
        entries.add(LocationLogEntry(
          lat: flat.location.latitude,
          lng: flat.location.longitude,
          heading: flat.heading,
          speed: flat.speed,
          timestamp: flat.logTimestamp,
        ));
      }
    }

    entries.addAll(LocationSegmentModel.flattenSegments(segmentDocs));
    entries.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return entries;
  }

  @override
  Future<List<RideStudentModel>> fetchRideStudents({
    required String rideId,
    required String viewerUid,
    required bool censorOthers,
  }) async {
    final snap = await _rideStudents(rideId).get();
    final students = snap.docs.map((d) => RideStudentModel.fromFirestore(d)).toList();
    if (!censorOthers) return students;

    final viewerStudentIds = students
        .where((s) => s.guardianIds.contains(viewerUid))
        .map((s) => s.studentId)
        .toSet();

    return students.map((s) {
      return viewerStudentIds.contains(s.studentId) ? s : _censor(s);
    }).toList();
  }

  RideStudentModel _censor(RideStudentModel s) {
    return RideStudentModel(
      studentId: s.studentId,
      guardianIds: s.guardianIds,
      studentSnapshot: const StudentSnapshot(name: 'Student •••', studentCode: 'XX-XXXX'),
      studentStatus: s.studentStatus,
      otpCode: '------',
      etaToStudent: s.etaToStudent,
      pickupLocation: const Location(latitude: 0, longitude: 0),
      dropOffLocation: const Location(latitude: 0, longitude: 0),
      pickupAddress: '••• Hidden •••',
      dropOffAddress: '••• Hidden •••',
      distanceInKm: 0,
      pickupTime: s.pickupTime,
      dropOffTime: s.dropOffTime,
      tripDirection: s.tripDirection,
      payment: RidePayment(amount: 0, status: s.payment.status, paymentTime: s.payment.paymentTime),
    );
  }
}
