import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/role_selection_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/oauth_onboarding_page.dart';
import '../../features/auth/presentation/pages/driver_pending_page.dart';
import '../../features/auth/presentation/pages/suspended_page.dart';

final List<RouteBase> authRoutes = [
  GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
  GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
  GoRoute(
    path: '/role-selection',
    builder: (context, state) => const RoleSelectionPage(),
  ),
  GoRoute(
    path: '/register/:roleType',
    builder: (context, state) {
      final roleType = state.pathParameters['roleType'] ?? 'parent';
      return RegisterPage(rolePath: roleType);
    },
  ),
  GoRoute(
    path: '/oauth-onboarding',
    builder: (context, state) => const OauthOnboardingPage(),
  ),
  GoRoute(
    path: '/driver-pending',
    builder: (context, state) => const DriverPendingPage(),
  ),
  GoRoute(
    path: '/suspended',
    builder: (context, state) => const AccountRestrictedPage(),
  ),

];
