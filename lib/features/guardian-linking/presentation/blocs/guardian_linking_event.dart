part of 'guardian_linking_bloc.dart';

abstract class GuardianLinkingEvent extends Equatable {
  const GuardianLinkingEvent();

  @override
  List<Object?> get props => [];
}

class WatchLinkedStudentsEvent extends GuardianLinkingEvent {
  final String parentId;

  const WatchLinkedStudentsEvent({required this.parentId});

  @override
  List<Object?> get props => [parentId];
}

class LinkedStudentsUpdatedEvent extends GuardianLinkingEvent {
  final List<GuardianLink> linkedStudents; 

  const LinkedStudentsUpdatedEvent({required this.linkedStudents});

  @override
  List<Object?> get props => [linkedStudents];
}

class SearchStudentEvent extends GuardianLinkingEvent {
  final String studentCode;

  const SearchStudentEvent({required this.studentCode});

  @override
  List<Object?> get props => [studentCode];
}

class SubmitLinkRequestEvent extends GuardianLinkingEvent {
  final String studentId;
  final String studentName; 
  final String studentCode; 
  final String studentClass; 
  final String parentId;
  final String parentName;

  const SubmitLinkRequestEvent({
    required this.studentId,
    required this.studentName,
    required this.studentCode,
    required this.studentClass,
    required this.parentId,
    required this.parentName,
  });

  @override
  List<Object?> get props => [
    studentId,
    studentName,
    studentCode,
    studentClass,
    parentId,
    parentName,
  ];
}

class RemoveLinkEvent extends GuardianLinkingEvent {
  final String studentId;
  final String parentId;

  const RemoveLinkEvent({required this.studentId, required this.parentId});

  @override
  List<Object?> get props => [studentId, parentId];
}
