part of 'guardian_linking_bloc.dart';

enum SearchStatus { initial, loading, success, failure }

enum ActionStatus { initial, loading, success, failure }

class GuardianLinkingState extends Equatable {
  final List<GuardianLink> approvedStudents;
  final List<GuardianLink> pendingStudents;
  final List<GuardianLink> rejectedStudents;
  final bool isStreaming;

  final SearchStatus searchStatus;
  final Student? searchedStudent;
  final String? searchErrorMessage;

  final ActionStatus actionStatus;
  final String? actionErrorMessage;

  const GuardianLinkingState({
    this.approvedStudents = const [],
    this.pendingStudents = const [],
    this.rejectedStudents = const [],
    this.isStreaming = false,
    this.searchStatus = SearchStatus.initial,
    this.searchedStudent,
    this.searchErrorMessage,
    this.actionStatus = ActionStatus.initial,
    this.actionErrorMessage,
  });

  GuardianLinkingState copyWith({
    List<GuardianLink>? approvedStudents,
    List<GuardianLink>? pendingStudents,
    List<GuardianLink>? rejectedStudents,
    bool? isStreaming,
    SearchStatus? searchStatus,
    Student? searchedStudent,
    String? searchErrorMessage,
    ActionStatus? actionStatus,
    String? actionErrorMessage,
  }) {
    return GuardianLinkingState(
      approvedStudents: approvedStudents ?? this.approvedStudents,
      pendingStudents: pendingStudents ?? this.pendingStudents,
      rejectedStudents: rejectedStudents ?? this.rejectedStudents,
      isStreaming: isStreaming ?? this.isStreaming,
      searchStatus: searchStatus ?? this.searchStatus,
      searchedStudent: searchedStudent ?? this.searchedStudent,
      searchErrorMessage: searchErrorMessage ?? this.searchErrorMessage,
      actionStatus: actionStatus ?? this.actionStatus,
      actionErrorMessage: actionErrorMessage ?? this.actionErrorMessage,
    );
  }

  @override
  List<Object?> get props => [
    approvedStudents,
    pendingStudents,
    rejectedStudents,
    isStreaming,
    searchStatus,
    searchedStudent,
    searchErrorMessage,
    actionStatus,
    actionErrorMessage,
  ];
}
