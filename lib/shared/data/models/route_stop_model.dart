import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/ride.dart';
import 'location_model.dart';

class RouteStopModel extends RouteStop {
  const RouteStopModel({
    required super.studentIds,
    required super.type,
    required super.addressLabel,
    required super.location,
    required super.sequenceOrder,
    required super.plannedArrivalTime,
    required super.tripDirection,
    required super.stopTarget,
    super.completedAt,
  });

  factory RouteStopModel.fromMap(Map<String, dynamic> map) {
    return RouteStopModel(
      studentIds:
          (map['studentIds'] as List<dynamic>?)
              ?.map((id) => id as String)
              .toList() ??
          const [],
      type: StopType.values.byName(map['type'] as String),
      addressLabel: map['addressLabel'] as String,
      location: LocationModel.fromGeoPoint(map['location'] as GeoPoint),
      sequenceOrder: map['sequenceOrder'] as int,
      plannedArrivalTime: (map['plannedArrivalTime'] as Timestamp).toDate(),
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
      tripDirection: TripDirection.values.byName(map['tripType'] as String),
      stopTarget: StopTarget.values.byName(map['stopTarget'] as String),
    );
  }

  static Map<String, dynamic> toMap(RouteStop stop) {
    return {
      'studentIds': stop.studentIds,
      'type': stop.type.name,
      'addressLabel': stop.addressLabel,
      'location': LocationModel.toGeoPoint(stop.location),
      'sequenceOrder': stop.sequenceOrder,
      'plannedArrivalTime': Timestamp.fromDate(stop.plannedArrivalTime),
      'completedAt': stop.completedAt != null
          ? Timestamp.fromDate(stop.completedAt!)
          : null,
      'tripType': stop.tripDirection.name,
      'stopTarget': stop.stopTarget.name,
    };
  }
}
