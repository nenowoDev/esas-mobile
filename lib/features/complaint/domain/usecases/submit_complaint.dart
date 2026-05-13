import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../../../../shared/domain/entities/complaint.dart';
import '../repositories/i_complaint_repository.dart';

class SubmitComplaint {
  final IComplaintRepository repository;

  const SubmitComplaint(this.repository);

  Future<Either<Failure, Unit>> call(Complaint complaint) =>
      repository.submitComplaint(complaint);
}
