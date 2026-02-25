import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_it/get_it.dart';

import '../../features/profile/data/datasources/profile_remote_data_source.dart';
import '../../features/profile/presentation/blocs/profile_bloc.dart';
import '../../features/profile/domain/repositories/i_profile_repository.dart';

import 'package:esas_mobile/features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/usecases/get_user_profile_usecase.dart';
import '../../features/profile/domain/usecases/save_home_address_usecase.dart';
import '../../features/profile/domain/usecases/update_user_profile_usecase.dart';

void initProfileInjection(GetIt sl) {
  sl.registerFactory<ProfileBloc>(
    () => ProfileBloc(
      getUserProfileUseCase: sl(),
      updateUserProfileUseCase: sl(),
      saveHomeAddressUseCase: sl(),
    ),
  );

  sl.registerLazySingleton<GetUserProfileUseCase>(
    () => GetUserProfileUseCase(sl()),
  );
  sl.registerLazySingleton<UpdateUserProfileUseCase>(
    () => UpdateUserProfileUseCase(sl()),
  );
  sl.registerLazySingleton<SaveHomeAddressUseCase>(
    () => SaveHomeAddressUseCase(sl()),
  );

  sl.registerLazySingleton<IProfileRepository>(
    () => ProfileRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<IProfileRemoteDataSource>(
    () => ProfileRemoteDataSourceImpl(firestore: sl<FirebaseFirestore>()),
  );
}
