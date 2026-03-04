import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/price_settings.dart';

class PriceSettingsModel extends PriceSettings {
  const PriceSettingsModel({
    required super.id,
    required super.basePrice,
    required super.priceMultiplier,
    required super.startDate,
    required super.responsibleAdmin,
    required super.adminSnapshot,
  });

  factory PriceSettingsModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PriceSettingsModel(
      id: doc.id,
      basePrice: (data['basePrice'] as num).toDouble(),
      priceMultiplier: (data['priceMultiplier'] as num).toDouble(),
      startDate: (data['startDate'] as Timestamp).toDate(),
      responsibleAdmin: data['responsibleAdmin'] as String,
      adminSnapshot: Map<String, dynamic>.from(data['adminSnapshot'] as Map),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'basePrice': basePrice,
      'priceMultiplier': priceMultiplier,
      'startDate': Timestamp.fromDate(startDate),
      'responsibleAdmin': responsibleAdmin,
      'adminSnapshot': adminSnapshot,
    };
  }
}
