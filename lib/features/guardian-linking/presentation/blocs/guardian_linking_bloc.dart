import 'dart:async';
import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/usecases/search_student_by_code_usecase.dart';
import '../../domain/usecases/request_guardian_link_usecase.dart';
import '../../domain/usecases/remove_guardian_link_usecase.dart';
import '../../domain/usecases/get_linked_students_stream_usecase.dart';
import 'package:esas_mobile/shared/domain/entities/student.dart';

part 'guardian_linking_event.dart';
part 'guardian_linking_state.dart';

class GuardianLinkingBloc
    extends Bloc<GuardianLinkingEvent, GuardianLinkingState> {
  final SearchStudentByCodeUseCase _searchStudentByCodeUseCase;
  final RequestGuardianLinkUseCase _requestGuardianLinkUseCase;
  final RemoveGuardianLinkUseCase _removeGuardianLinkUseCase;
  final GetLinkedStudentsStreamUseCase _getLinkedStudentsStreamUseCase;

  StreamSubscription<List<GuardianLink>>? _linkedStudentsSubscription;

  GuardianLinkingBloc({
    required SearchStudentByCodeUseCase searchStudentByCodeUseCase,
    required RequestGuardianLinkUseCase requestGuardianLinkUseCase,
    required RemoveGuardianLinkUseCase removeGuardianLinkUseCase,
    required GetLinkedStudentsStreamUseCase getLinkedStudentsStreamUseCase,
  }) : _searchStudentByCodeUseCase = searchStudentByCodeUseCase,
       _requestGuardianLinkUseCase = requestGuardianLinkUseCase,
       _removeGuardianLinkUseCase = removeGuardianLinkUseCase,
       _getLinkedStudentsStreamUseCase = getLinkedStudentsStreamUseCase,
       super(const GuardianLinkingState()) {
    on<WatchLinkedStudentsEvent>(_onWatchLinkedStudents);
    on<LinkedStudentsUpdatedEvent>(_onLinkedStudentsUpdated);
    on<SearchStudentEvent>(_onSearchStudent);
    on<SubmitLinkRequestEvent>(_onSubmitLinkRequest);
    on<RemoveLinkEvent>(_onRemoveLink);
  }

  Future<void> _onWatchLinkedStudents(
    WatchLinkedStudentsEvent event,
    Emitter<GuardianLinkingState> emit,
  ) async {
    emit(state.copyWith(isStreaming: true));

    await _linkedStudentsSubscription?.cancel();

    _linkedStudentsSubscription = _getLinkedStudentsStreamUseCase
        .execute(event.parentId)
        .listen(
          (links) {
            add(LinkedStudentsUpdatedEvent(linkedStudents: links));
          },
          onError: (_) {
            add(const LinkedStudentsUpdatedEvent(linkedStudents: []));
          },
        );
  }

  void _onLinkedStudentsUpdated(
    LinkedStudentsUpdatedEvent event,
    Emitter<GuardianLinkingState> emit,
  ) {
    emit(
      state.copyWith(
        approvedStudents: event.linkedStudents
            .where((l) => l.status == LinkStatus.approved)
            .toList(),
        pendingStudents: event.linkedStudents
            .where((l) => l.status == LinkStatus.pending)
            .toList(),
        rejectedStudents: event.linkedStudents
            .where((l) => l.status == LinkStatus.rejected)
            .toList(),
        isStreaming: false,
      ),
    );
  }

  Future<void> _onSearchStudent(
    SearchStudentEvent event,
    Emitter<GuardianLinkingState> emit,
  ) async {
    emit(
      state.copyWith(
        searchStatus: SearchStatus.loading,
        searchedStudent: null,
        searchErrorMessage: null,
      ),
    );

    try {
      final student = await _searchStudentByCodeUseCase.execute(
        event.studentCode,
      );
      emit(
        state.copyWith(
          searchStatus: SearchStatus.success,
          searchedStudent: student,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          searchStatus: SearchStatus.failure,
          searchErrorMessage: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _onSubmitLinkRequest(
    SubmitLinkRequestEvent event,
    Emitter<GuardianLinkingState> emit,
  ) async {
    emit(
      state.copyWith(
        actionStatus: ActionStatus.loading,
        actionErrorMessage: null,
      ),
    );

    try {
      await _requestGuardianLinkUseCase.execute(
        studentId: event.studentId,
        studentName: event.studentName,
        studentCode: event.studentCode,
        studentClass: event.studentClass,
        parentId: event.parentId,
        parentName: event.parentName,
      );
      emit(
        state.copyWith(
          actionStatus: ActionStatus.success,
          searchStatus: SearchStatus.initial,
          searchedStudent: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          actionStatus: ActionStatus.failure,
          actionErrorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onRemoveLink(
    RemoveLinkEvent event,
    Emitter<GuardianLinkingState> emit,
  ) async {
    emit(
      state.copyWith(
        actionStatus: ActionStatus.loading,
        actionErrorMessage: null,
      ),
    );

    try {
      await _removeGuardianLinkUseCase.execute(
        studentId: event.studentId,
        parentId: event.parentId,
      );
      emit(state.copyWith(actionStatus: ActionStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          actionStatus: ActionStatus.failure,
          actionErrorMessage: e.toString(),
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _linkedStudentsSubscription?.cancel();
    return super.close();
  }
}
