part of 'complaint_bloc.dart';

enum ComplaintSubmitStatus { initial, submitting, success, failure }

class ComplaintState extends Equatable {
  final ComplaintSubmitStatus status;
  final String? errorMessage;

  const ComplaintState({
    this.status = ComplaintSubmitStatus.initial,
    this.errorMessage,
  });

  ComplaintState copyWith({
    ComplaintSubmitStatus? status,
    String? errorMessage,
  }) {
    return ComplaintState(
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage];
}
