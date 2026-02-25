import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import 'package:esas_mobile/features/ride_management/data/datasources/ride_management_remote_data_source.dart';
import 'package:esas_mobile/features/ride_management/data/datasources/ride_history_remote_data_source.dart';

import 'package:esas_mobile/features/ride_management/data/repositories/ride_management_repository_impl.dart';
import 'package:esas_mobile/features/ride_management/data/repositories/ride_history_repository_impl.dart';
import 'package:esas_mobile/features/ride_management/domain/repositories/i_ride_management_repository.dart';
import 'package:esas_mobile/features/ride_management/domain/repositories/i_ride_history_repository.dart';

import 'package:esas_mobile/features/ride_management/domain/usecases/accept_ride_student.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/cancel_ride_student.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/complete_ride.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/complete_route_stop.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/confirm_payment.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/mark_student_dropped_off.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/mark_student_picked_up.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/push_location_log.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/recalculate_stop_order.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/reject_ride_student.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/start_ride.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/watch_active_ride.dart';
import 'package:esas_mobile/features/ride_management/domain/usecases/watch_ride_students.dart';

import 'package:esas_mobile/features/ride_management/presentation/bloc/dispatch/ride_dispatch_bloc.dart';
import 'package:esas_mobile/features/ride_management/presentation/bloc/active_ride/active_ride_bloc.dart';
import 'package:esas_mobile/features/ride_management/presentation/bloc/ride_history/ride_history_bloc.dart';
import 'package:esas_mobile/features/ride_management/presentation/bloc/ride_tracking/ride_tracking_bloc.dart';

void initRideManagementInjection(GetIt sl) {

  sl.registerFactory<RideDispatchBloc>(
    () => RideDispatchBloc(
      watchActiveRide: sl(),
      watchRideStudents: sl(),
      acceptRideStudent: sl(),
      rejectRideStudent: sl(),
      startRide: sl(),
    ),
  );

  sl.registerFactory<ActiveRideBloc>(
    () => ActiveRideBloc(
      watchActiveRide: sl(),
      watchRideStudents: sl(),
      pushLocationLog: sl(),
      confirmPayment: sl(),
      completeRouteStop: sl(),
      cancelRideStudent: sl(),
      completeRide: sl(),
      acceptRideStudent: sl(),
      rejectRideStudent: sl(),
      recalculateStopOrder: sl(),
      repository:
          sl<IRideManagementRepository>(),
    ),
  );

  sl.registerFactory<RideHistoryBloc>(
    () => RideHistoryBloc(repository: sl<IRideHistoryRepository>()),
  );

  sl.registerFactory<RideTrackingBloc>(
    () => RideTrackingBloc(
      historyRepository: sl<IRideHistoryRepository>(),
      rideRepository: sl<IRideManagementRepository>(),
      firebaseAuth: sl<fb_auth.FirebaseAuth>(),
    ),
  );

  sl.registerLazySingleton(
    () => WatchActiveRide(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => WatchRideStudents(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => AcceptRideStudent(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => RejectRideStudent(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(() => StartRide(sl<IRideManagementRepository>()));
  sl.registerLazySingleton(
    () => PushLocationLog(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => ConfirmPayment(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => MarkStudentPickedUp(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => MarkStudentDroppedOff(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => CancelRideStudent(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(() => CompleteRide(sl<IRideManagementRepository>()));
  sl.registerLazySingleton(
    () => CompleteRouteStop(sl<IRideManagementRepository>()),
  );
  sl.registerLazySingleton(
    () => RecalculateStopOrder(sl<IRideManagementRepository>()),
  );

  sl.registerLazySingleton<IRideManagementRepository>(
    () => RideManagementRepositoryImpl(
      remoteDataSource: sl<RideManagementRemoteDataSource>(),
    ),
  );

  sl.registerLazySingleton<IRideHistoryRepository>(
    () => RideHistoryRepositoryImpl(
      remoteDataSource: sl<RideHistoryRemoteDataSource>(),
    ),
  );

  sl.registerLazySingleton<RideManagementRemoteDataSource>(
    () => RideManagementRemoteDataSourceImpl(
      firebaseAuth: sl<fb_auth.FirebaseAuth>(),
      firestore: sl<FirebaseFirestore>(),
      httpClient: sl<http.Client>(),
    ),
  );

  sl.registerLazySingleton<RideHistoryRemoteDataSource>(
    () => RideHistoryRemoteDataSourceImpl(firestore: sl<FirebaseFirestore>()),
  );
}
