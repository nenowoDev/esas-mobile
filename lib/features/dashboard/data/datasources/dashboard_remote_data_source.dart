import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class DashboardRemoteDataSource {
  Future<bool> setAvailabilityStatus({required bool isAvailable});
  Future<void> deleteEmptyRideContainer({required String rideId});
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  DashboardRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  @override
  Future<bool> setAvailabilityStatus({required bool isAvailable}) async {
    final currentUid = _firebaseAuth.currentUser?.uid;
    if (currentUid == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Dashboard Operation Aborted: No authenticated driver session token discovered.',
      );
    }

    await _firestore.collection('users').doc(currentUid).update({
      'isAvailable': isAvailable,
    });

    return isAvailable;
  }

  @override
  Future<void> deleteEmptyRideContainer({required String rideId}) async {
    final currentUid = _firebaseAuth.currentUser?.uid;
    if (currentUid == null) return;

    final rideRef = _firestore.collection('rides').doc(rideId);
    final studentsSnapshot = await rideRef.collection('rideStudents').limit(1).get();

    if (studentsSnapshot.docs.isEmpty) {
      await _firestore.runTransaction((transaction) async {
        transaction.delete(rideRef);
        transaction.update(_firestore.collection('users').doc(currentUid), {
          'activeRideId': null,
        });
      });
    }
  }
}
