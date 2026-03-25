part of 'dashboard_bloc.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class DashboardToggleAvailabilityRequested extends DashboardEvent {
  final bool isAvailable;

  const DashboardToggleAvailabilityRequested({required this.isAvailable});

  @override
  List<Object?> get props => [isAvailable];
}
