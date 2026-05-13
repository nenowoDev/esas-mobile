part of 'complaint_bloc.dart';

abstract class ComplaintEvent extends Equatable {
  const ComplaintEvent();

  @override
  List<Object?> get props => [];
}

class ComplaintFormSubmitted extends ComplaintEvent {
  final String rideId;
  final String driverId;
  final DriverSnapshot driverSnapshot;
  final String parentId;
  final String parentName;
  final String subject;
  final String description;

  const ComplaintFormSubmitted({
    required this.rideId,
    required this.driverId,
    required this.driverSnapshot,
    required this.parentId,
    required this.parentName,
    required this.subject,
    required this.description,
  });

  @override
  List<Object?> get props => [
        rideId,
        driverId,
        driverSnapshot,
        parentId,
        parentName,
        subject,
        description,
      ];
}
