import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/ride.dart';
import 'location_model.dart';

class LocationLogEntryModel extends LocationLog {
  const LocationLogEntryModel({
    required super.location,
    required super.heading,
    required super.speed,
    required super.logTimestamp,
  });

  factory LocationLogEntryModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LocationLogEntryModel(
      location: LocationModel.fromGeoPoint(data['location'] as GeoPoint),
      heading: (data['heading'] as num).toDouble(),
      speed: (data['speed'] as num).toDouble(),
      logTimestamp: (data['logTimestamp'] as Timestamp).toDate(),
    );
  }

  static Map<String, dynamic> toFirestore(LocationLog log) {
    return {
      'location': LocationModel.toGeoPoint(log.location),
      'heading': log.heading,
      'speed': log.speed,
      'logTimestamp': Timestamp.fromDate(log.logTimestamp),
    };
  }
}

class LocationSegmentModel {
  final int segmentIndex;
  final List<LocationLogEntry> entries;
  final int count;
  final DateTime createdAt;

  const LocationSegmentModel({
    required this.segmentIndex,
    required this.entries,
    required this.count,
    required this.createdAt,
  });

  factory LocationSegmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawEntries = (data['entries'] as List<dynamic>);

    final entries = rawEntries.map((e) {
      final m = e as Map<String, dynamic>;
      return LocationLogEntry(
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        heading: (m['heading'] as num).toDouble(),
        speed: (m['speed'] as num).toDouble(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (m['timestamp'] as num).toInt(),
        ),
      );
    }).toList();

    return LocationSegmentModel(
      segmentIndex: (data['segmentIndex'] as num).toInt(),
      entries: entries,
      count: (data['count'] as num).toInt(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  static List<LocationLogEntry> flattenSegments(List<DocumentSnapshot> docs) {
    final allEntries = <LocationLogEntry>[];
    for (final doc in docs) {
      final segment = LocationSegmentModel.fromFirestore(doc);
      allEntries.addAll(segment.entries);
    }
    allEntries.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return allEntries;
  }
}

class LocationLogEntry {
  final double lat;
  final double lng;
  final double heading;
  final double speed;
  final DateTime timestamp;

  const LocationLogEntry({
    required this.lat,
    required this.lng,
    required this.heading,
    required this.speed,
    required this.timestamp,
  });
}
