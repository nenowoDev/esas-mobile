import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/app_config.dart';
import 'location_model.dart';

const double kDefaultPricePerKm = 1.5;

class AppConfigModel extends AppConfig {
  const AppConfigModel({
    required super.schoolName,
    required super.schoolLocation,
    required super.schoolAddress,
    required super.pricePerKm,
    required super.updatedAt,
    required super.updatedBy,
  });

  factory AppConfigModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppConfigModel(
      schoolName: data['schoolName'] as String,
      schoolLocation: LocationModel.fromGeoPoint(data['schoolLocation'] as GeoPoint),
      schoolAddress: data['schoolAddress'] as String,
      pricePerKm:
          (data['pricePerKm'] as num?)?.toDouble() ?? kDefaultPricePerKm,
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      updatedBy: data['updatedBy'] as String,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'schoolName': schoolName,
      'schoolLocation': LocationModel.toGeoPoint(schoolLocation),
      'schoolAddress': schoolAddress,
      'pricePerKm': pricePerKm,
      'updatedAt': Timestamp.fromDate(updatedAt),
      'updatedBy': updatedBy,
    };
  }
}
