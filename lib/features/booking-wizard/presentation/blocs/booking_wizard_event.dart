part of 'booking_wizard_bloc.dart';

abstract class BookingWizardEvent extends Equatable {
  const BookingWizardEvent();

  @override
  List<Object?> get props => [];
}

class BookingWizardStarted extends BookingWizardEvent {
  final bool isTeacher;

  const BookingWizardStarted({required this.isTeacher});

  @override
  List<Object?> get props => [isTeacher];
}

class BookingStudentSelected extends BookingWizardEvent {
  final Student student;

  const BookingStudentSelected(this.student);

  @override
  List<Object?> get props => [student];
}

class BookingAddressSelected extends BookingWizardEvent {
  final AddressProfile address;

  const BookingAddressSelected(this.address);

  @override
  List<Object?> get props => [address];
}

class BookingRouteSelected extends BookingWizardEvent {
  final String pickupType;

  const BookingRouteSelected(this.pickupType);

  @override
  List<Object?> get props => [pickupType];
}

class BookingDriverSelected extends BookingWizardEvent {
  final User driver;

  const BookingDriverSelected(this.driver);

  @override
  List<Object?> get props => [driver];
}

class BookingFormSubmitted extends BookingWizardEvent {}

class BookingStepBackRequested extends BookingWizardEvent {}
