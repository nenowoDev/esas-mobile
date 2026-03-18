import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:esas_mobile/core/constant/apikeys.dart';
import 'package:esas_mobile/shared/data/models/user_model.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';

abstract class AuthRemoteDataSource {
  Stream<UserModel?> watchCurrentUser();
  Future<UserModel> loginWithEmail(String email, String password);
  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  });
  Future<UserModel> signInWithGoogle();
  Future<UserModel> completeOAuthOnboarding({
    required String uid,
    required String email,
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final fb_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  AuthRemoteDataSourceImpl({
    fb_auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth ?? fb_auth.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  @override
  Stream<UserModel?> watchCurrentUser() {
    return _firebaseAuth.authStateChanges().switchMap((fbUser) {
      if (fbUser == null) {
        return Stream.value(null);
      }

      return _firestore
          .collection('users')
          .doc(fbUser.uid)
          .snapshots()
          .map((doc) {
        if (!doc.exists) return null;
        return UserModel.fromFirestore(doc);
      });
    });
  }

  @override
  Future<UserModel> loginWithEmail(String email, String password) async {
    final credentials = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final doc =
        await _firestore.collection('users').doc(credentials.user!.uid).get();
    if (!doc.exists) {
      throw fb_auth.FirebaseAuthException(
        code: 'user-not-found',
        message:
            'The profile document corresponding to this authentication credential is missing.',
      );
    }
    return UserModel.fromFirestore(doc);
  }

  @override
  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  }) async {
    final credentials = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = credentials.user!.uid;
    final initialStatus =
        role == UserRole.driver ? UserStatus.pending : UserStatus.approved;

    final newUser = UserModel(
      id: uid,
      role: role,
      guardianRole: guardianRole,
      status: initialStatus,
      displayName: displayName,
      email: email,
      phone: phone,
      createdAt: DateTime.now(),
      vehicleInfo: vehicleInfo,
      isAvailable: role == UserRole.driver ? false : null,
      activeRideId: null,
      currentLocation: null,
    );

    await _firestore.collection('users').doc(uid).set(newUser.toFirestore());
    return newUser;
  }

  @override
  Future<UserModel> signInWithGoogle() async {
    try {
      await _googleSignIn.initialize(
        serverClientId: ApiKeys.googleServerClientId,
      );
      final GoogleSignInAccount googleAccount =
          await _googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth =
          googleAccount.authentication;

      if (googleAuth.idToken == null) {
        throw fb_auth.FirebaseAuthException(
          code: 'missing-id-token',
          message:
              'Google authentication aborted: Failed to resolve secure authentication payload.',
        );
      }

      final fb_auth.AuthCredential credential =
          fb_auth.GoogleAuthProvider.credential(idToken: googleAuth.idToken);
      final fb_auth.UserCredential credentials =
          await _firebaseAuth.signInWithCredential(credential);

      final uid = credentials.user!.uid;
      final doc =
          await _firestore.collection('users').doc(uid).get();

      if (!doc.exists) {
        throw fb_auth.FirebaseAuthException(
          code: 'onboarding-required',
          message: 'missing profile document',
        );
      }

      return UserModel.fromFirestore(doc);
    } on GoogleSignInException catch (e) {
      throw fb_auth.FirebaseAuthException(
        code: 'google-sign-in-failed',
        message:
            'Google Identity platform verification halted: ${e.description}',
      );
    }
  }

  @override
  Future<UserModel> completeOAuthOnboarding({
    required String uid,
    required String email,
    required String displayName,
    required String phone,
    required UserRole role,
    GuardianRole? guardianRole,
    VehicleInfo? vehicleInfo,
  }) async {
    final initialStatus =
        role == UserRole.driver ? UserStatus.pending : UserStatus.approved;

    final onboardingUser = UserModel(
      id: uid,
      role: role,
      guardianRole: guardianRole,
      status: initialStatus,
      displayName: displayName,
      email: email,
      phone: phone,
      createdAt: DateTime.now(),
      vehicleInfo: vehicleInfo,
      isAvailable: role == UserRole.driver ? false : null,
      activeRideId: null,
      currentLocation: null,
    );

    await _firestore
        .collection('users')
        .doc(uid)
        .set(onboardingUser.toFirestore());
    return onboardingUser;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> logout() async {
    final currentUid = _firebaseAuth.currentUser?.uid;
    if (currentUid != null) {
      final doc =
          await _firestore.collection('users').doc(currentUid).get();
      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        if (userData['role'] == UserRole.driver.name) {
          await _firestore.collection('users').doc(currentUid).update({
            'isAvailable': false,
          });
        }
      }
    }
    await _googleSignIn.signOut();
    await _firebaseAuth.signOut();
  }
}

extension _SwitchMap<T> on Stream<T> {
  Stream<R> switchMap<R>(Stream<R> Function(T) mapper) {
    return asyncExpand((value) => mapper(value));
  }
}
