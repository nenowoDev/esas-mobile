part of 'dashboard_bloc.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();
  
  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardAvailabilityUpdateSuccess extends DashboardState {
  final bool isAvailable;

  const DashboardAvailabilityUpdateSuccess({required this.isAvailable});

  @override
  List<Object?> get props => [isAvailable];
}

class DashboardFailure extends DashboardState {
  final String errorMessage;

  const DashboardFailure({required this.errorMessage});

  @override
  List<Object?> get props => [errorMessage];
}
