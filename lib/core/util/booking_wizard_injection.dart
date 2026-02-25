import 'package:esas_mobile/core/constant/apikeys.dart';
import 'package:esas_mobile/features/booking-wizard/data/services/google_maps_distance_service.dart';
import 'package:esas_mobile/features/booking-wizard/domain/services/distance_service.dart';
import 'package:esas_mobile/features/booking-wizard/domain/usecases/get_route_distance.dart';
import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../../features/booking-wizard/presentation/blocs/booking_wizard_bloc.dart';

import '../../features/booking-wizard/domain/usecases/get_all_students_roster.dart';
import '../../features/booking-wizard/domain/usecases/get_available_drivers.dart';
import '../../features/booking-wizard/domain/usecases/get_linked_children.dart';
import '../../features/booking-wizard/domain/usecases/request_ride_seat.dart';
import '../../features/booking-wizard/domain/usecases/get_school_location.dart';
import '../../features/booking-wizard/domain/usecases/get_school_address.dart';
import '../../features/booking-wizard/domain/usecases/get_price_per_km.dart';

import '../../features/booking-wizard/data/repositories/booking_wizard_repository_impl.dart';
import '../../features/booking-wizard/domain/repositories/booking_wizard_repository.dart';
import '../../features/booking-wizard/data/datasources/booking_wizard_remote_data_source.dart';

import 'package:http/http.dart' as http;

void initBookingWizardInjection(GetIt sl) {
  sl.registerFactory<BookingWizardBloc>(
    () => BookingWizardBloc(
      getAllStudentsRoster: sl<GetAllStudentsRoster>(),
      getLinkedChildren: sl<GetLinkedChildren>(),
      getAvailableDrivers: sl<GetAvailableDrivers>(),
      requestRideSeat: sl<RequestRideSeat>(),
      getSchoolLocation: sl<GetSchoolLocation>(),
      getSchoolAddress: sl<GetSchoolAddress>(),
      getRouteDistance: sl<GetRouteDistance>(),
      getPricePerKm: sl<GetPricePerKm>(),
    ),
  );

  sl.registerLazySingleton<GetAllStudentsRoster>(
    () => GetAllStudentsRoster(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<GetAvailableDrivers>(
    () => GetAvailableDrivers(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<GetLinkedChildren>(
    () => GetLinkedChildren(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<RequestRideSeat>(
    () => RequestRideSeat(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<GetSchoolLocation>(
    () => GetSchoolLocation(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<GetSchoolAddress>(
    () => GetSchoolAddress(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<GetPricePerKm>(
    () => GetPricePerKm(sl<BookingWizardRepository>()),
  );
  sl.registerLazySingleton<GetRouteDistance>(
    () => GetRouteDistance(sl<DistanceService>()),
  );

  sl.registerLazySingleton<BookingWizardRepository>(
    () => BookingWizardRepositoryImpl(
      remoteDataSource: sl<BookingWizardRemoteDataSource>(),
    ),
  );

  sl.registerLazySingleton<DistanceService>(
    () => GoogleMapsDistanceService(
      client: sl<http.Client>(),
      apiKey: ApiKeys.googleMapsPlacesKey,
    ),
  );

  sl.registerLazySingleton<BookingWizardRemoteDataSource>(
    () => BookingWizardRemoteDataSourceImpl(
      firebaseAuth: sl<fb_auth.FirebaseAuth>(),
      firestore: sl<FirebaseFirestore>(),
    ),
  );
}
