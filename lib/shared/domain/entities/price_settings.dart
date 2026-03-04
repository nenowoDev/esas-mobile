import 'package:equatable/equatable.dart';

class PriceSettings extends Equatable {
  final String id;
  final double basePrice;
  final double priceMultiplier;
  final DateTime startDate;
  final String responsibleAdmin;
  final Map<String, dynamic> adminSnapshot;

  const PriceSettings({
    required this.id,
    required this.basePrice,
    required this.priceMultiplier,
    required this.startDate,
    required this.responsibleAdmin,
    required this.adminSnapshot,
  });

  @override
  List<Object?> get props => [
    id,
    basePrice,
    priceMultiplier,
    startDate,
    responsibleAdmin,
    adminSnapshot,
  ];
}
