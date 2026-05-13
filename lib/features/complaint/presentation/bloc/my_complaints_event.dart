part of 'my_complaints_bloc.dart';

abstract class MyComplaintsEvent extends Equatable {
  const MyComplaintsEvent();

  @override
  List<Object?> get props => [];
}

class MyComplaintsStarted extends MyComplaintsEvent {
  final String parentId;

  const MyComplaintsStarted(this.parentId);

  @override
  List<Object?> get props => [parentId];
}

class _MyComplaintsUpdated extends MyComplaintsEvent {
  final List<Complaint> complaints;

  const _MyComplaintsUpdated(this.complaints);

  @override
  List<Object?> get props => [complaints];
}

class _MyComplaintsError extends MyComplaintsEvent {
  final String message;

  const _MyComplaintsError(this.message);

  @override
  List<Object?> get props => [message];
}
