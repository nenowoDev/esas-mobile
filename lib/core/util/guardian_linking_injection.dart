import 'package:get_it/get_it.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/guardian-linking/data/datasources/guardian_linking_remote_ds.dart';
import '../../features/guardian-linking/data/repositories/guardian_linking_repository_impl.dart';
import '../../features/guardian-linking/domain/repositories/i_guardian_linking_repository.dart';
import '../../features/guardian-linking/domain/usecases/search_student_by_code_usecase.dart';
import '../../features/guardian-linking/domain/usecases/request_guardian_link_usecase.dart';
import '../../features/guardian-linking/domain/usecases/remove_guardian_link_usecase.dart';
import '../../features/guardian-linking/domain/usecases/get_linked_students_stream_usecase.dart';
import '../../features/guardian-linking/presentation/blocs/guardian_linking_bloc.dart';

void initGuardianLinkingInjection(GetIt sl) {
  sl.registerFactory(
    () => GuardianLinkingBloc(
      searchStudentByCodeUseCase: sl(),
      requestGuardianLinkUseCase: sl(),
      removeGuardianLinkUseCase: sl(),
      getLinkedStudentsStreamUseCase: sl(),
    ),
  );

  sl.registerLazySingleton(() => SearchStudentByCodeUseCase(sl()));
  sl.registerLazySingleton(() => RequestGuardianLinkUseCase(sl()));
  sl.registerLazySingleton(() => RemoveGuardianLinkUseCase(sl()));
  sl.registerLazySingleton(() => GetLinkedStudentsStreamUseCase(sl()));

  sl.registerLazySingleton<IGuardianLinkingRepository>(
    () => GuardianLinkingRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<IGuardianLinkingRemoteDataSource>(
    () =>
        GuardianLinkingRemoteDataSourceImpl(firestore: sl<FirebaseFirestore>()),
  );
}
