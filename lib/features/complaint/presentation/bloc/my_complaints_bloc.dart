import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/domain/entities/complaint.dart';
import '../../domain/usecases/watch_my_complaints.dart';

part 'my_complaints_event.dart';
part 'my_complaints_state.dart';

class MyComplaintsBloc extends Bloc<MyComplaintsEvent, MyComplaintsState> {
  final WatchMyComplaints watchMyComplaints;

  StreamSubscription? _sub;

  MyComplaintsBloc({required this.watchMyComplaints})
      : super(const MyComplaintsState()) {
    on<MyComplaintsStarted>(_onStarted);
    on<_MyComplaintsUpdated>(_onUpdated);
    on<_MyComplaintsError>(_onError);
  }

  Future<void> _onStarted(
    MyComplaintsStarted event,
    Emitter<MyComplaintsState> emit,
  ) async {
    emit(state.copyWith(status: MyComplaintsStatus.loading));
    await _sub?.cancel();
    _sub = watchMyComplaints(event.parentId).listen(
      (result) => result.fold(
        (failure) => add(_MyComplaintsError(failure.message)),
        (complaints) => add(_MyComplaintsUpdated(complaints)),
      ),
    );
  }

  void _onUpdated(_MyComplaintsUpdated event, Emitter<MyComplaintsState> emit) {
    emit(state.copyWith(
      status: MyComplaintsStatus.loaded,
      complaints: event.complaints,
    ));
  }

  void _onError(_MyComplaintsError event, Emitter<MyComplaintsState> emit) {
    emit(state.copyWith(
      status: MyComplaintsStatus.error,
      errorMessage: event.message,
    ));
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
