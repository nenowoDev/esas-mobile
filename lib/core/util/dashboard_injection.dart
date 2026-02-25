import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../../features/dashboard/presentation/blocs/dashboard_bloc.dart';
import '../../features/dashboard/domain/usecases/toggle_driver_availability.dart';
import '../../features/dashboard/data/repositories/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/repositories/dashboard_repository.dart';
import '../../features/dashboard/data/datasources/dashboard_remote_data_source.dart';

void initDashboardInjection(GetIt sl) {
  sl.registerFactory<DashboardBloc>(
    () => DashboardBloc(
      toggleDriverAvailability: sl<ToggleDriverAvailability>(),
    ),
  );

  sl.registerLazySingleton<ToggleDriverAvailability>(
    () => ToggleDriverAvailability(sl<DashboardRepository>()),
  );

  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(
      remoteDataSource: sl<DashboardRemoteDataSource>(),
    ),
  );

  sl.registerLazySingleton<DashboardRemoteDataSource>(
    () => DashboardRemoteDataSourceImpl(
      firebaseAuth: sl<fb_auth.FirebaseAuth>(),
      firestore: sl<FirebaseFirestore>(),
    ),
  );
}
