import 'package:esas_mobile/core/router/ride_history_routes.dart';
import 'package:esas_mobile/core/router/ride_management_routes.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../shared/domain/entities/user.dart';
import 'bloc_refresh_listenable.dart';

import 'navigation_error_page.dart';

import 'auth_routes.dart';
import 'dashboard_routes.dart';
import 'booking_wizard_routes.dart';
import 'guardian_linking_routes.dart';
import 'profile_routes.dart';
import 'complaint_routes.dart';

class AppRouter {
  final AuthBloc authBloc;

  AppRouter({required this.authBloc});

  late final GoRouter router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: BlocRefreshListenable<AuthBloc, AuthState>(authBloc),

    redirect: (BuildContext context, GoRouterState state) {
      final authState = authBloc.state;
      final currentPath = state.matchedLocation;

      final isLoggingIn = currentPath == '/login';
      final isSelectingRole = currentPath == '/role-selection';
      final isRegistering = currentPath.startsWith('/register');
      final isAccessingAuthPages =
          isLoggingIn || isSelectingRole || isRegistering;

      if (authState is AuthInitial) {
        return currentPath == '/splash' ? null : '/splash';
      }

      if (authState is AuthUnauthenticated) {
        if (isAccessingAuthPages) return null;
        return '/login';
      }

      if (authState is AuthOAuthOnboardingRequired) {
        if (currentPath == '/oauth-onboarding') return null;
        return '/oauth-onboarding';
      }

      if (authState is AuthAuthenticated) {
        final User user = authState.user;

        if (user.status == UserStatus.suspended) {
          if (currentPath == '/suspended') return null;
          return '/suspended';
        }

        if (user.role == UserRole.driver && user.status == UserStatus.pending) {
          if (currentPath == '/driver-pending') return null;
          return '/driver-pending';
        }

        if (isAccessingAuthPages ||
            currentPath == '/splash' ||
            currentPath == '/oauth-onboarding' ||
            currentPath == '/account-restricted' ||
            currentPath == '/driver-pending') {
          return '/dashboard';
        }

        return null;
      }

      return null;
    },

    routes: [
      ...authRoutes,
      ...dashboardRoutes,
      ...bookingWizardRoutes,
      ...guardianLinkingRoutes,
      ...profileRoutes,
      ...rideManagementRoutes,
      ...rideHistoryRoutes,
      ...complaintRoutes,
    ],

    errorBuilder: (context, state) => NavigationErrorPage(error: state.error),
  );
}
