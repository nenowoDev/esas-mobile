import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/ride.dart';
import 'driver_snapshot_model.dart';
import 'location_model.dart';
import 'route_stop_model.dart';

class RideModel extends Ride {
  const RideModel({
    required super.id,
    required super.driverId,
    required super.driverSnapshot,
    required super.rideStatus,
    required super.currentLocation,
    required super.currentHeading,
    super.youtubeUrl,
    required super.stopOrder,
    required super.createdAt,
    super.endedAt,
  });

  factory RideModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RideModel(
      id: doc.id,
      driverId: data['driverId'] as String,
      driverSnapshot: DriverSnapshotModel.fromMap(
        data['driverSnapshot'] as Map<String, dynamic>,
      ),
      rideStatus: RideStatus.values.byName(data['rideStatus'] as String),
      currentLocation: LocationModel.fromGeoPoint(
        data['currentLocation'] as GeoPoint,
      ),
      currentHeading: (data['currentHeading'] as num).toDouble(),
      youtubeUrl: data['youtubeUrl'] as String?,
      stopOrder: (data['stopOrder'] as List<dynamic>)
          .map((e) => RouteStopModel.fromMap(e as Map<String, dynamic>))
          .toList(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'driverId': driverId,
      'driverSnapshot': DriverSnapshotModel.toMap(driverSnapshot),
      'rideStatus': rideStatus.name,
      'currentLocation': LocationModel.toGeoPoint(currentLocation),
      'currentHeading': currentHeading,
      'youtubeUrl': youtubeUrl,
      'stopOrder': stopOrder.map((e) => RouteStopModel.toMap(e)).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
    };
  }
}
