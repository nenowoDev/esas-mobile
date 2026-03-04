import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/address_profile.dart';
import 'location_model.dart';

class AddressProfileModel extends AddressProfile {
  const AddressProfileModel({
    required super.id,
    required super.parentId, 
    required super.label,
    required super.fullAddress,
    required super.location,
  });

  factory AddressProfileModel.fromEntity(AddressProfile entity) {
    return AddressProfileModel(
      id: entity.id,
      label: entity.label,
      fullAddress: entity.fullAddress,
      location: entity.location,
      parentId: entity.parentId,
    );
  }

  factory AddressProfileModel.fromMap(Map<String, dynamic> map) {
    return AddressProfileModel(
      id: map['id'] as String,
      parentId: map['parentId'] as String, 
      label: map['label'] as String,
      fullAddress: map['fullAddress'] as String,
      location: LocationModel.fromGeoPoint(map['location'] as GeoPoint),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'fullAddress': fullAddress,
      'location': LocationModel.toGeoPoint(location),
      'parentId': parentId, 
    };
  }
}
