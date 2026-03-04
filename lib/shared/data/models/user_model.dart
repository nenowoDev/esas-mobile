import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user.dart';
import 'address_profile_model.dart';
import 'location_model.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.role,
    super.guardianRole,
    required super.status,
    required super.displayName,
    required super.email,
    required super.phone,
    required super.createdAt,
    super.vehicleInfo,
    super.isAvailable,
    super.activeRideId,
    super.currentLocation,
    super.savedHomeAddress,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    VehicleInfo? vehicle;
    if (data['vehicleInfo'] != null) {
      final vData = data['vehicleInfo'] as Map<String, dynamic>;
      vehicle = VehicleInfo(
        vehicleNo: vData['vehicleNo'] as String,
        model: vData['model'] as String,
        color: vData['color'] as String,
        seatCapacity: vData['seatCapacity'] as int,
      );
    }

    return UserModel(
      id: doc.id,
      role: UserRole.values.byName(data['role'] as String),
      guardianRole: data['guardianRole'] != null
          ? GuardianRole.values.byName(data['guardianRole'] as String)
          : null,
      status: UserStatus.values.byName(data['status'] as String),
      displayName: data['displayName'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      vehicleInfo: vehicle,
      isAvailable: data['isAvailable'] as bool?,
      activeRideId: data['activeRideId'] as String?,
      currentLocation: data['currentLocation'] != null
          ? LocationModel.fromGeoPoint(data['currentLocation'] as GeoPoint)
          : null,
      savedHomeAddress: data['savedHomeAddress'] != null
          ? AddressProfileModel.fromMap(
              Map<String, dynamic>.from(data['savedHomeAddress'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    Map<String, dynamic>? vehicleMap;
    if (vehicleInfo != null) {
      vehicleMap = {
        'vehicleNo': vehicleInfo!.vehicleNo,
        'model': vehicleInfo!.model,
        'color': vehicleInfo!.color,
        'seatCapacity': vehicleInfo!.seatCapacity,
      };
    }

    return {
      'role': role.name,
      'guardianRole': guardianRole?.name,
      'status': status.name,
      'displayName': displayName,
      'email': email,
      'phone': phone,
      'createdAt': Timestamp.fromDate(createdAt),
      'vehicleInfo': vehicleMap,
      'isAvailable': isAvailable,
      'activeRideId': activeRideId,
      'currentLocation': currentLocation != null
          ? LocationModel.toGeoPoint(currentLocation!)
          : null,
    };
  }
}
