import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../../shared/domain/entities/complaint.dart';
import '../../domain/repositories/i_complaint_repository.dart';
import '../datasources/complaint_remote_data_source.dart';

class ComplaintRepositoryImpl implements IComplaintRepository {
  final ComplaintRemoteDataSource remoteDataSource;

  const ComplaintRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, Unit>> submitComplaint(Complaint complaint) async {
    try {
      await remoteDataSource.submitComplaint(complaint);
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Stream<Either<Failure, List<Complaint>>> watchMyComplaints(String parentId) {
    return remoteDataSource
        .watchMyComplaints(parentId)
        .map<Either<Failure, List<Complaint>>>((list) => Right(list))
        .handleError((Object e) => Left(ServerFailure(e.toString())));
  }
}
