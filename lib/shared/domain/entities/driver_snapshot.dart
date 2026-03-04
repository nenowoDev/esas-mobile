import 'package:equatable/equatable.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';

class DriverSnapshot extends Equatable {
  final String displayName;
  final String email;
  final String phone;
  final VehicleInfo vehicleInfo;

  const DriverSnapshot({
    required this.displayName,
    required this.email,
    required this.phone,
    required this.vehicleInfo,
  });

  @override
  List<Object?> get props => [
        displayName,
        email,
        phone,
        vehicleInfo,
      ];
}
