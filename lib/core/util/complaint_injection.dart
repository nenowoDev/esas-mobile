import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_it/get_it.dart';

import '../../features/complaint/data/datasources/complaint_remote_data_source.dart';
import '../../features/complaint/data/repositories/complaint_repository_impl.dart';
import '../../features/complaint/domain/repositories/i_complaint_repository.dart';
import '../../features/complaint/domain/usecases/submit_complaint.dart';
import '../../features/complaint/domain/usecases/watch_my_complaints.dart';
import '../../features/complaint/presentation/bloc/complaint_bloc.dart';
import '../../features/complaint/presentation/bloc/my_complaints_bloc.dart';

void initComplaintInjection(GetIt sl) {
  sl.registerFactory<ComplaintBloc>(
    () => ComplaintBloc(submitComplaint: sl<SubmitComplaint>()),
  );
  sl.registerFactory<MyComplaintsBloc>(
    () => MyComplaintsBloc(watchMyComplaints: sl<WatchMyComplaints>()),
  );

  sl.registerLazySingleton<SubmitComplaint>(
    () => SubmitComplaint(sl<IComplaintRepository>()),
  );
  sl.registerLazySingleton<WatchMyComplaints>(
    () => WatchMyComplaints(sl<IComplaintRepository>()),
  );

  sl.registerLazySingleton<IComplaintRepository>(
    () => ComplaintRepositoryImpl(
      remoteDataSource: sl<ComplaintRemoteDataSource>(),
    ),
  );

  sl.registerLazySingleton<ComplaintRemoteDataSource>(
    () => ComplaintRemoteDataSourceImpl(firestore: sl<FirebaseFirestore>()),
  );
}
