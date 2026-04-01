import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/shared/data/models/address_profile_model.dart';
import 'package:esas_mobile/shared/data/models/user_model.dart';

abstract class IProfileRemoteDataSource {
  Future<DocumentSnapshot> getUserProfile(String uid);

  Future<void> updateUserProfile(UserModel userModel);

  Future<void> saveParentHomeAddressAtomic({
    required String parentId,
    required AddressProfileModel homeAddressModel,
  });
}

class ProfileRemoteDataSourceImpl implements IProfileRemoteDataSource {
  final FirebaseFirestore firestore;

  ProfileRemoteDataSourceImpl({required this.firestore});

  @override
  Future<DocumentSnapshot> getUserProfile(String uid) async {
    final doc = await firestore.collection('users').doc(uid).get();
    if (!doc.exists) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'not-found',
        message: 'User profile does not exist.',
      );
    }
    return doc;
  }

  @override
  Future<void> updateUserProfile(UserModel userModel) async {
    await firestore
        .collection('users')
        .doc(userModel.id)
        .update(userModel.toFirestore());
  }

  @override
  Future<void> saveParentHomeAddressAtomic({
    required String parentId,
    required AddressProfileModel homeAddressModel,
  }) async {
    final batch = firestore.batch();
    final addressMap = homeAddressModel.toMap();

    final parentUserRef = firestore.collection('users').doc(parentId);
    batch.update(parentUserRef, {'savedHomeAddress': addressMap});

    final guardianLinksSnapshot = await firestore
        .collectionGroup('guardianLinks')
        .where('parentId', isEqualTo: parentId)
        .where('status',isEqualTo: "approved")
        .get();

    for (var linkDoc in guardianLinksSnapshot.docs) {
      final guardianLinkRef = linkDoc.reference;
      final studentDocRef = guardianLinkRef.parent.parent!;

      batch.update(guardianLinkRef, {
        'addresses': [addressMap],
      });

      final studentSnapshot = await studentDocRef.get();
      if (studentSnapshot.exists) {
        final studentData = studentSnapshot.data() as Map<String, dynamic>;
        final currentAddressesRaw =
            studentData['availableAddresses'] as List<dynamic>? ?? [];

        List<Map<String, dynamic>> updatedAddresses = currentAddressesRaw
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((addr) => addr['parentId'] != parentId)
            .toList();

        updatedAddresses.add(addressMap);

        batch.update(studentDocRef, {'availableAddresses': updatedAddresses});
      }
    }

    await batch.commit();
  }
}
