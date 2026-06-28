import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/core/constant/apikeys.dart';
import 'package:esas_mobile/shared/data/services/fallback_route_service.dart';
import 'package:esas_mobile/shared/data/services/google_route_service.dart';
import 'package:esas_mobile/shared/data/services/osrm_route_service.dart';
import 'package:esas_mobile/shared/domain/services/route_service.dart';
import 'package:esas_mobile/core/util/booking_wizard_injection.dart';
import 'package:esas_mobile/core/util/complaint_injection.dart';
import 'package:esas_mobile/core/util/guardian_linking_injection.dart';
import 'package:esas_mobile/core/util/profile_injection.dart';
import 'package:esas_mobile/core/util/ride_management_injection.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http; 
import 'auth_injection.dart';
import 'dashboard_injection.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencyInjection() async {
  sl.registerLazySingleton<fb_auth.FirebaseAuth>(
    () => fb_auth.FirebaseAuth.instance,
  );
  sl.registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance);
  sl.registerLazySingleton<GoogleSignIn>(() => GoogleSignIn.instance);
  sl.registerLazySingleton<http.Client>(() => http.Client());

  // Road-route geometry: Google Routes first, free OSRM server as fallback.
  sl.registerLazySingleton<RouteService>(
    () => FallbackRouteService([
      GoogleRouteService(
        client: sl<http.Client>(),
        apiKey: ApiKeys.googleMapsPlacesKey,
      ),
      OsrmRouteService(client: sl<http.Client>()),
    ]),
  );
  initAuthInjection(sl);
  initDashboardInjection(sl);
  initBookingWizardInjection(sl);
  initGuardianLinkingInjection(sl);
  initProfileInjection(sl);
  initRideManagementInjection(sl);
  initComplaintInjection(sl);
}
