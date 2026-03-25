import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/usecases/toggle_driver_availability.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final ToggleDriverAvailability _toggleDriverAvailability;

  DashboardBloc({
    required ToggleDriverAvailability toggleDriverAvailability,
  })  : _toggleDriverAvailability = toggleDriverAvailability,
        super(DashboardInitial()) {
    on<DashboardToggleAvailabilityRequested>(_onToggleAvailability);
  }

  Future<void> _onToggleAvailability(
    DashboardToggleAvailabilityRequested event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardLoading());

    final result = await _toggleDriverAvailability(isAvailable: event.isAvailable);

    result.fold(
      (failure) => emit(DashboardFailure(errorMessage: failure.message)),
      (isAvailable) => emit(DashboardAvailabilityUpdateSuccess(isAvailable: isAvailable)),
    );
  }
}
