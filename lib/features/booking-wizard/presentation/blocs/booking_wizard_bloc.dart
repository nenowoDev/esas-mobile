import 'package:esas_mobile/features/booking-wizard/domain/usecases/get_route_distance.dart';
import 'package:esas_mobile/features/booking-wizard/domain/usecases/get_school_location.dart';
import 'package:esas_mobile/features/booking-wizard/domain/usecases/get_school_address.dart';
import 'package:esas_mobile/shared/domain/entities/address_profile.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/usecases/get_linked_children.dart';
import '../../domain/usecases/get_all_students_roster.dart';
import '../../domain/usecases/get_available_drivers.dart';
import '../../domain/usecases/get_price_per_km.dart';
import '../../domain/usecases/request_ride_seat.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';

part 'booking_wizard_event.dart';
part 'booking_wizard_state.dart';

class BookingWizardBloc extends Bloc<BookingWizardEvent, BookingWizardState> {
  final GetLinkedChildren getLinkedChildren;
  final GetAllStudentsRoster getAllStudentsRoster;
  final GetAvailableDrivers getAvailableDrivers;
  final RequestRideSeat requestRideSeat;
  final GetSchoolLocation getSchoolLocation;
  final GetSchoolAddress getSchoolAddress;
  final GetRouteDistance getRouteDistance;
  final GetPricePerKm getPricePerKm;

  BookingWizardBloc({
    required this.getLinkedChildren,
    required this.getAllStudentsRoster,
    required this.getAvailableDrivers,
    required this.requestRideSeat,
    required this.getSchoolLocation,
    required this.getSchoolAddress,
    required this.getRouteDistance,
    required this.getPricePerKm,
  }) : super(const BookingWizardState()) {
    on<BookingWizardStarted>(_onStarted);
    on<BookingStudentSelected>(_onStudentSelected);
    on<BookingAddressSelected>(_onAddressSelected); 
    on<BookingRouteSelected>(_onRouteSelected);   
    on<BookingDriverSelected>(_onDriverSelected);
    on<BookingFormSubmitted>(_onFormSubmitted);
    on<BookingStepBackRequested>(_onStepBack);
  }

  Future<void> _onStarted(
    BookingWizardStarted event,
    Emitter<BookingWizardState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    final priceFuture = getPricePerKm();
    final schoolFuture = getSchoolLocation();
    final schoolAddressFuture = getSchoolAddress();
    final studentsFuture =
        event.isTeacher ? getAllStudentsRoster() : getLinkedChildren();

    final pricePerKm =
        (await priceFuture).getOrElse((_) => state.pricePerKm);
    final schoolLocation =
        (await schoolFuture).fold((_) => state.schoolLocation, (loc) => loc);
    final schoolAddress = (await schoolAddressFuture)
        .fold((_) => state.schoolAddress, (addr) => addr);
    final failureOrStudents = await studentsFuture;

    failureOrStudents.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (students) => emit(state.copyWith(
        isLoading: false,
        availableStudents: students,
        pricePerKm: pricePerKm,
        schoolLocation: schoolLocation,
        schoolAddress: schoolAddress,
      )),
    );
  }

  void _onStudentSelected(
    BookingStudentSelected event,
    Emitter<BookingWizardState> emit,
  ) {
    if (event.student.activeRideId != null &&
        event.student.activeRideId!.isNotEmpty) {
      emit(
        state.copyWith(
          errorMessage:
              "${event.student.name} is already assigned to an active ride profile.",
          isLoading: false,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        selectedStudent: event.student,
        selectedAddress: null, 
        errorMessage: null,
        currentStep: BookingWizardStep.chooseAddress, 
      ),
    );
  }

  Future<void> _onAddressSelected(
    BookingAddressSelected event,
    Emitter<BookingWizardState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));

    final studentHomeLocation = event.address.location;

    final schoolLocation = await _resolveSchoolLocation();
    if (schoolLocation == null) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Could not resolve the school location.',
      ));
      return;
    }

    final double estimatedDistance =
        await getRouteDistance(studentHomeLocation, schoolLocation);

    final String schoolTextAddress =
        state.schoolAddress.isNotEmpty ? state.schoolAddress : 'School';

    emit(
      state.copyWith(
        isLoading: false,
        selectedAddress: event.address,
        distanceInKm: estimatedDistance,
        schoolLocation: schoolLocation,
        pickupLocationAddress: event.address.fullAddress,
        dropOffLocationAddress: schoolTextAddress,
        errorMessage: null,
        currentStep: BookingWizardStep.chooseRoute,
      ),
    );
  }

  String get _schoolLabel =>
      state.schoolAddress.isNotEmpty ? state.schoolAddress : 'School';

  Future<Location?> _resolveSchoolLocation() async {
    if (state.schoolLocation != null) return state.schoolLocation;
    final res = await getSchoolLocation();
    return res.fold((_) => null, (loc) => loc);
  }

  Future<void> _onRouteSelected(
    BookingRouteSelected event,
    Emitter<BookingWizardState> emit,
  ) async {
    if (state.selectedStudent == null || state.selectedAddress == null) return;

    emit(state.copyWith(isLoading: true, errorMessage: null));

    final studentHomeLocation = state.selectedAddress!.location;

    final schoolLocation = await _resolveSchoolLocation();
    if (schoolLocation == null) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Could not resolve the school location.',
      ));
      return;
    }

    Location pickup;
    Location dropOff;
    TripDirection routeStopType;
    String pickupAddress;
    String dropOffAddress;

    if (event.pickupType == "home") {
      pickup = studentHomeLocation;
      dropOff = schoolLocation;
      routeStopType = TripDirection.toSchool;
      pickupAddress =
          state.pickupLocationAddress ?? state.selectedAddress!.fullAddress;
      dropOffAddress = state.dropOffLocationAddress ?? _schoolLabel;
    } else {
      pickup = schoolLocation;
      dropOff = studentHomeLocation;
      routeStopType = TripDirection.fromSchool;
      pickupAddress = state.dropOffLocationAddress ?? _schoolLabel;
      dropOffAddress =
          state.pickupLocationAddress ?? state.selectedAddress!.fullAddress;
    }

    final failureOrDrivers = await getAvailableDrivers();

    failureOrDrivers.fold(
      (failure) => emit(
        state.copyWith(isLoading: false, errorMessage: failure.message),
      ),
      (drivers) {
        if (drivers.isEmpty) {
          emit(
            state.copyWith(
              isLoading: false,
              errorMessage: "No available drivers found at this moment.",
            ),
          );
        } else {
          emit(
            state.copyWith(
              isLoading: false,
              pickupType: event.pickupType,
              resolvedPickupLocation: pickup,
              resolvedDropOffLocation: dropOff,
              availableDrivers: drivers,
              currentStep: BookingWizardStep.chooseDriver,
              routeStopType: routeStopType,
              pickupLocationAddress: pickupAddress,
              dropOffLocationAddress: dropOffAddress,
            ),
          );
        }
      },
    );
  }

  void _onDriverSelected(
    BookingDriverSelected event,
    Emitter<BookingWizardState> emit,
  ) {
    final double rawFare = state.distanceInKm * state.pricePerKm;
    final double computedFare = double.parse(rawFare.toStringAsFixed(2));

    emit(
      state.copyWith(
        selectedDriver: event.driver,
        calculatedFare: computedFare,
        currentStep: BookingWizardStep.confirmSummary,
      ),
    );
  }

  Future<void> _onFormSubmitted(
    BookingFormSubmitted event,
    Emitter<BookingWizardState> emit,
  ) async {
    if (state.selectedDriver == null ||
        state.selectedStudent == null ||
        state.pickupType == null ||
        state.resolvedPickupLocation == null ||
        state.resolvedDropOffLocation == null ||
        state.routeStopType == null) {
      return;
    }

    emit(state.copyWith(isLoading: true, errorMessage: null));

    final result = await requestRideSeat(
      driver: state.selectedDriver!,
      student: state.selectedStudent!,
      pickupType: state.pickupType!,
      pickupLocation: state.resolvedPickupLocation!,
      dropOffLocation: state.resolvedDropOffLocation!,
      calculatedFare: state.calculatedFare,
      routeStopType: state.routeStopType!,
      dropOffAddress: state.dropOffLocationAddress!,
      pickupAddress: state.pickupLocationAddress!,
      distanceInKm: state.distanceInKm,
    );

    result.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (_) => emit(state.copyWith(isLoading: false, isSubmissionSuccess: true)),
    );
  }

  void _onStepBack(
    BookingStepBackRequested event,
    Emitter<BookingWizardState> emit,
  ) {
    switch (state.currentStep) {
      case BookingWizardStep.chooseStudent:
        break;
      case BookingWizardStep.chooseAddress:
        emit(state.copyWith(currentStep: BookingWizardStep.chooseStudent));
        break;
      case BookingWizardStep.chooseRoute:
        emit(state.copyWith(currentStep: BookingWizardStep.chooseAddress));
        break;
      case BookingWizardStep.chooseDriver:
        emit(state.copyWith(currentStep: BookingWizardStep.chooseRoute));
        break;
      case BookingWizardStep.confirmSummary:
        emit(state.copyWith(currentStep: BookingWizardStep.chooseDriver));
        break;
    }
  }
}
