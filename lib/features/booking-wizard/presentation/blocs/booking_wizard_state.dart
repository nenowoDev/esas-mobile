part of 'booking_wizard_bloc.dart';

enum BookingWizardStep {
  chooseStudent,
  chooseAddress,
  chooseRoute,
  chooseDriver,
  confirmSummary,
}

class BookingWizardState extends Equatable {
  final BookingWizardStep currentStep;
  final List<Student> availableStudents;
  final Student? selectedStudent;
  final AddressProfile? selectedAddress;
  final String? pickupType;
  final Location? resolvedPickupLocation;
  final Location? resolvedDropOffLocation;
  final String? pickupLocationAddress;
  final String? dropOffLocationAddress;
  final double distanceInKm;
  final double pricePerKm;
  final Location? schoolLocation;
  final String schoolAddress;
  final List<User> availableDrivers;
  final User? selectedDriver;
  final double calculatedFare;
  final bool isLoading;
  final String? errorMessage;
  final bool isSubmissionSuccess;
  final TripDirection? routeStopType;

  const BookingWizardState({
    this.currentStep = BookingWizardStep.chooseStudent,
    this.availableStudents = const [],
    this.selectedStudent,
    this.selectedAddress,
    this.pickupType,
    this.resolvedPickupLocation,
    this.resolvedDropOffLocation,
    this.pickupLocationAddress,
    this.dropOffLocationAddress,
    this.distanceInKm = 0,
    this.pricePerKm = 0,
    this.schoolLocation,
    this.schoolAddress = '',
    this.availableDrivers = const [],
    this.selectedDriver,
    this.calculatedFare = 0.0,
    this.isLoading = false,
    this.errorMessage,
    this.isSubmissionSuccess = false,
    this.routeStopType,
  });

  BookingWizardState copyWith({
    BookingWizardStep? currentStep,
    List<Student>? availableStudents,
    Student? selectedStudent,
    AddressProfile? selectedAddress,
    String? pickupType,
    Location? resolvedPickupLocation,
    Location? resolvedDropOffLocation,
    String? pickupLocationAddress,
    String? dropOffLocationAddress,
    double? distanceInKm,
    double? pricePerKm,
    Location? schoolLocation,
    String? schoolAddress,
    List<User>? availableDrivers,
    User? selectedDriver,
    double? calculatedFare,
    bool? isLoading,
    String? errorMessage,
    bool? isSubmissionSuccess,
    TripDirection? routeStopType,
  }) {
    return BookingWizardState(
      currentStep: currentStep ?? this.currentStep,
      availableStudents: availableStudents ?? this.availableStudents,
      selectedStudent: selectedStudent ?? this.selectedStudent,
      selectedAddress: selectedAddress ?? this.selectedAddress,
      pickupType: pickupType ?? this.pickupType,
      resolvedPickupLocation:
          resolvedPickupLocation ?? this.resolvedPickupLocation,
      resolvedDropOffLocation:
          resolvedDropOffLocation ?? this.resolvedDropOffLocation,
      pickupLocationAddress:
          pickupLocationAddress ?? this.pickupLocationAddress,
      dropOffLocationAddress:
          dropOffLocationAddress ?? this.dropOffLocationAddress,
      distanceInKm: distanceInKm ?? this.distanceInKm,
      pricePerKm: pricePerKm ?? this.pricePerKm,
      schoolLocation: schoolLocation ?? this.schoolLocation,
      schoolAddress: schoolAddress ?? this.schoolAddress,
      availableDrivers: availableDrivers ?? this.availableDrivers,
      selectedDriver: selectedDriver ?? this.selectedDriver,
      calculatedFare: calculatedFare ?? this.calculatedFare,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      isSubmissionSuccess: isSubmissionSuccess ?? this.isSubmissionSuccess,
      routeStopType: routeStopType ?? this.routeStopType,
    );
  }

  @override
  List<Object?> get props => [
    currentStep,
    availableStudents,
    selectedStudent,
    selectedAddress,
    pickupType,
    resolvedPickupLocation,
    resolvedDropOffLocation,
    pickupLocationAddress,
    dropOffLocationAddress,
    distanceInKm,
    pricePerKm,
    schoolLocation,
    schoolAddress,
    availableDrivers,
    selectedDriver,
    calculatedFare,
    isLoading,
    errorMessage,
    isSubmissionSuccess,
    routeStopType,
  ];
}
