import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/domain/entities/complaint.dart';
import '../../../../shared/domain/entities/driver_snapshot.dart';
import '../../../../shared/domain/entities/parent_snapshot.dart';
import '../../domain/usecases/submit_complaint.dart';

part 'complaint_event.dart';
part 'complaint_state.dart';

class ComplaintBloc extends Bloc<ComplaintEvent, ComplaintState> {
  final SubmitComplaint submitComplaint;

  ComplaintBloc({required this.submitComplaint})
      : super(const ComplaintState()) {
    on<ComplaintFormSubmitted>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    ComplaintFormSubmitted event,
    Emitter<ComplaintState> emit,
  ) async {
    emit(state.copyWith(status: ComplaintSubmitStatus.submitting));

    final complaint = Complaint(
      id: '',
      parentId: event.parentId,
      driverId: event.driverId,
      rideId: event.rideId,
      parentSnapshot: ParentSnapshot(name: event.parentName),
      driverSnapshot: event.driverSnapshot,
      subject: event.subject.trim(),
      description: event.description.trim(),
      status: ComplaintStatus.open,
      createdAt: DateTime.now(),
    );

    final result = await submitComplaint(complaint);

    result.fold(
      (failure) => emit(state.copyWith(
        status: ComplaintSubmitStatus.failure,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(status: ComplaintSubmitStatus.success)),
    );
  }
}
