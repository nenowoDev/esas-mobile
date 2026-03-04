import 'package:equatable/equatable.dart';
import 'location.dart';

class AddressProfile extends Equatable {
  final String id;
  final String parentId;
  final String label;
  final String fullAddress;
  final Location location;

  const AddressProfile({
    required this.id,
    required this.parentId,
    required this.label,
    required this.fullAddress,
    required this.location,
  });

  @override
  List<Object?> get props => [id, parentId, label, fullAddress, location];
}
