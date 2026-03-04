import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/location.dart';

class LocationModel extends Location {
  const LocationModel({
    required super.latitude,
    required super.longitude,
  });

  factory LocationModel.fromGeoPoint(GeoPoint geoPoint) {
    return LocationModel(
      latitude: geoPoint.latitude,
      longitude: geoPoint.longitude,
    );
  }

  static GeoPoint toGeoPoint(Location location) {
    return GeoPoint(location.latitude, location.longitude);
  }
}
