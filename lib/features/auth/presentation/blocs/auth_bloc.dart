import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../../domain/usecases/watch_current_user.dart';
import '../../domain/usecases/login_with_email.dart';
import '../../domain/usecases/register_with_email.dart';
import '../../domain/usecases/sign_in_with_google.dart';
import '../../domain/usecases/complete_oauth_onboarding.dart';
import '../../domain/usecases/send_password_reset_email.dart';
import '../../domain/usecases/logout.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final WatchCurrentUser _watchCurrentUser;
  final LoginWithEmail _loginWithEmail;
  final RegisterWithEmail _registerWithEmail;
  final SignInWithGoogle _signInWithGoogle;
  final CompleteOAuthOnboarding _completeOAuthOnboarding;
  final SendPasswordResetEmail _sendPasswordResetEmail;
  final Logout _logout;

  StreamSubscription<User?>? _authStreamSubscription;

  bool _oauthOnboardingPending = false;

  AuthBloc({
    required WatchCurrentUser watchCurrentUser,
    required LoginWithEmail loginWithEmail,
    required RegisterWithEmail registerWithEmail,
    required SignInWithGoogle signInWithGoogle,
    required CompleteOAuthOnboarding completeOAuthOnboarding,
    required SendPasswordResetEmail sendPasswordResetEmail,
    required Logout logout,
  }) : _watchCurrentUser = watchCurrentUser,
       _loginWithEmail = loginWithEmail,
       _registerWithEmail = registerWithEmail,
       _signInWithGoogle = signInWithGoogle,
       _completeOAuthOnboarding = completeOAuthOnboarding,
       _sendPasswordResetEmail = sendPasswordResetEmail,
       _logout = logout,
       super(AuthInitial()) {
    on<AuthInitializeSessionObserver>(_onInitializeSessionObserver);
    on<_AuthProfileStreamUpdated>(_onProfileStreamUpdated);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthCompleteOnboardingRequested>(_onCompleteOnboardingRequested);
    on<AuthForgotPasswordRequested>(_onForgotPasswordRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onInitializeSessionObserver(
    AuthInitializeSessionObserver event,
    Emitter<AuthState> emit,
  ) async {
    await _authStreamSubscription?.cancel();

    _authStreamSubscription = _watchCurrentUser().listen(
      (user) => add(_AuthProfileStreamUpdated(user)),
      onError: (error) => add(const _AuthProfileStreamUpdated(null)),
    );
  }

  void _onProfileStreamUpdated(
    _AuthProfileStreamUpdated event,
    Emitter<AuthState> emit,
  ) {
    final user = event.user;
    if (user != null) {
      _oauthOnboardingPending = false;
      emit(AuthAuthenticated(user: user));
    } else if (_oauthOnboardingPending) {
      emit(AuthOAuthOnboardingRequired());
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await _loginWithEmail(
      email: event.email,
      password: event.password,
    );

    result.fold(
      (failure) => emit(AuthFailureState(errorMessage: failure.message)),
      (user) => emit(AuthAuthenticated(user: user)),
    );
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await _registerWithEmail(
      email: event.email,
      password: event.password,
      displayName: event.displayName,
      phone: event.phone,
      role: event.role,
      guardianRole: event.guardianRole,
      vehicleInfo: event.vehicleInfo,
    );

    result.fold(
      (failure) => emit(AuthFailureState(errorMessage: failure.message)),
      (user) => emit(AuthAuthenticated(user: user)),
    );
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await _signInWithGoogle();

    result.fold((failure) {
      if (failure.message.contains('missing profile document')) {
        _oauthOnboardingPending = true;
        emit(AuthOAuthOnboardingRequired());
      } else {
        emit(AuthFailureState(errorMessage: failure.message));
      }
    }, (user) {
      _oauthOnboardingPending = false;
      emit(AuthAuthenticated(user: user));
    });
  }

  Future<void> _onCompleteOnboardingRequested(
    AuthCompleteOnboardingRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await _completeOAuthOnboarding(
      displayName: event.displayName,
      phone: event.phone,
      role: event.role,
      guardianRole: event.guardianRole,
      vehicleInfo: event.vehicleInfo,
    );

    result.fold(
      (failure) => emit(AuthFailureState(errorMessage: failure.message)),
      (user) {
        _oauthOnboardingPending = false;
        emit(AuthAuthenticated(user: user));
      },
    );
  }

  Future<void> _onForgotPasswordRequested(
    AuthForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await _sendPasswordResetEmail(email: event.email);

    result.fold(
      (failure) => emit(AuthFailureState(errorMessage: failure.message)),
      (_) => emit(AuthPasswordResetEmailSentSuccess()),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final result = await _logout();

    result.fold(
      (failure) => emit(AuthFailureState(errorMessage: failure.message)),
      (_) {
        _oauthOnboardingPending = false;
        emit(AuthUnauthenticated());
      },
    );
  }

  @override
  Future<void> close() {
    _authStreamSubscription?.cancel();
    return super.close();
  }
}
