import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:google_sign_in/google_sign_in.dart';

import '../../features/auth/domain/usecases/watch_current_user.dart';
import '../../features/auth/domain/usecases/login_with_email.dart';
import '../../features/auth/domain/usecases/register_with_email.dart';
import '../../features/auth/domain/usecases/sign_in_with_google.dart';
import '../../features/auth/domain/usecases/complete_oauth_onboarding.dart';
import '../../features/auth/domain/usecases/send_password_reset_email.dart';
import '../../features/auth/domain/usecases/logout.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/blocs/auth_bloc.dart';

void initAuthInjection(GetIt sl) {
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(
      watchCurrentUser: sl<WatchCurrentUser>(),
      loginWithEmail: sl<LoginWithEmail>(),
      registerWithEmail: sl<RegisterWithEmail>(),
      signInWithGoogle: sl<SignInWithGoogle>(),
      completeOAuthOnboarding: sl<CompleteOAuthOnboarding>(),
      sendPasswordResetEmail: sl<SendPasswordResetEmail>(),
      logout: sl<Logout>(),
    ),
  );

  sl.registerLazySingleton<WatchCurrentUser>(
    () => WatchCurrentUser(sl<AuthRepository>()),
  );
  sl.registerLazySingleton<LoginWithEmail>(
    () => LoginWithEmail(sl<AuthRepository>()),
  );
  sl.registerLazySingleton<RegisterWithEmail>(
    () => RegisterWithEmail(sl<AuthRepository>()),
  );
  sl.registerLazySingleton<SignInWithGoogle>(
    () => SignInWithGoogle(sl<AuthRepository>()),
  );
  sl.registerLazySingleton<CompleteOAuthOnboarding>(
    () => CompleteOAuthOnboarding(sl<AuthRepository>()),
  );
  sl.registerLazySingleton<SendPasswordResetEmail>(
    () => SendPasswordResetEmail(sl<AuthRepository>()),
  );
  sl.registerLazySingleton<Logout>(() => Logout(sl<AuthRepository>()));

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl<AuthRemoteDataSource>()),
  );

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(
      firebaseAuth: sl<fb_auth.FirebaseAuth>(),
      firestore: sl<FirebaseFirestore>(),
      googleSignIn: sl<GoogleSignIn>(),
    ),
  );
}
