part of 'my_complaints_bloc.dart';

enum MyComplaintsStatus { initial, loading, loaded, error }

class MyComplaintsState extends Equatable {
  final MyComplaintsStatus status;
  final List<Complaint> complaints;
  final String? errorMessage;

  const MyComplaintsState({
    this.status = MyComplaintsStatus.initial,
    this.complaints = const [],
    this.errorMessage,
  });

  MyComplaintsState copyWith({
    MyComplaintsStatus? status,
    List<Complaint>? complaints,
    String? errorMessage,
  }) {
    return MyComplaintsState(
      status: status ?? this.status,
      complaints: complaints ?? this.complaints,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, complaints, errorMessage];
}
