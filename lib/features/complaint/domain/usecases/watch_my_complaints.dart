import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../../shared/domain/entities/complaint.dart';
import '../repositories/i_complaint_repository.dart';

class WatchMyComplaints {
  final IComplaintRepository repository;

  const WatchMyComplaints(this.repository);

  Stream<Either<Failure, List<Complaint>>> call(String parentId) =>
      repository.watchMyComplaints(parentId);
}
