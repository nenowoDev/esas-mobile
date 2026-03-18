part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthInitializeSessionObserver extends AuthEvent {}

class _AuthProfileStreamUpdated extends AuthEvent {
  final User? user;
  const _AuthProfileStreamUpdated(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class AuthRegisterRequested extends AuthEvent {
  final String email;
  final String password;
  final String displayName;
  final String phone;
  final UserRole role;
  final GuardianRole? guardianRole;
  final VehicleInfo? vehicleInfo;

  const AuthRegisterRequested({
    required this.email,
    required this.password,
    required this.displayName,
    required this.phone,
    required this.role,
    this.guardianRole,
    this.vehicleInfo,
  });

  @override
  List<Object?> get props => [
        email,
        password,
        displayName,
        phone,
        role,
        guardianRole,
        vehicleInfo,
      ];
}

class AuthGoogleSignInRequested extends AuthEvent {}

class AuthCompleteOnboardingRequested extends AuthEvent {
  final String displayName;
  final String phone;
  final UserRole role;
  final GuardianRole? guardianRole;
  final VehicleInfo? vehicleInfo;

  const AuthCompleteOnboardingRequested({
    required this.displayName,
    required this.phone,
    required this.role,
    this.guardianRole,
    this.vehicleInfo,
  });

  @override
  List<Object?> get props => [
        displayName,
        phone,
        role,
        guardianRole,
        vehicleInfo,
      ];
}

class AuthForgotPasswordRequested extends AuthEvent {
  final String email;

  const AuthForgotPasswordRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

class AuthLogoutRequested extends AuthEvent {}
