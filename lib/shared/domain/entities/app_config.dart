import 'package:equatable/equatable.dart';
import 'location.dart';

class AppConfig extends Equatable {
  final String schoolName;
  final Location schoolLocation;
  final String schoolAddress;

  final double pricePerKm;

  final DateTime updatedAt;
  final String updatedBy;

  const AppConfig({
    required this.schoolName,
    required this.schoolLocation,
    required this.schoolAddress,
    required this.pricePerKm,
    required this.updatedAt,
    required this.updatedBy,
  });

  @override
  List<Object?> get props => [
    schoolName,
    schoolLocation,
    schoolAddress,
    pricePerKm,
    updatedAt,
    updatedBy,
  ];
}
