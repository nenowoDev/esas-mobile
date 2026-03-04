import '../../domain/entities/driver_snapshot.dart';
import '../../domain/entities/user.dart';

class DriverSnapshotModel extends DriverSnapshot {
  const DriverSnapshotModel({
    required super.displayName,
    required super.email,
    required super.phone,
    required super.vehicleInfo,
  });

  factory DriverSnapshotModel.fromMap(Map<String, dynamic> map) {
    final vData = map['vehicleInfo'] as Map<String, dynamic>;
    return DriverSnapshotModel(
      displayName: map['displayName'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      vehicleInfo: VehicleInfo(
        vehicleNo: vData['vehicleNo'] as String,
        model: vData['model'] as String,
        color: vData['color'] as String,
        seatCapacity: vData['seatCapacity'] as int,
      ),
    );
  }

  static Map<String, dynamic> toMap(DriverSnapshot snapshot) {
    return {
      'displayName': snapshot.displayName,
      'email': snapshot.email,
      'phone': snapshot.phone,
      'vehicleInfo': {
        'vehicleNo': snapshot.vehicleInfo.vehicleNo,
        'model': snapshot.vehicleInfo.model,
        'color': snapshot.vehicleInfo.color,
        'seatCapacity': snapshot.vehicleInfo.seatCapacity,
      },
    };
  }
}
