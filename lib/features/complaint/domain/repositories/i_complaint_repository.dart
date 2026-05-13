import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../../shared/domain/entities/complaint.dart';

abstract class IComplaintRepository {
  Future<Either<Failure, Unit>> submitComplaint(Complaint complaint);

  Stream<Either<Failure, List<Complaint>>> watchMyComplaints(String parentId);
}
