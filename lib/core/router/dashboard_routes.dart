import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart'; 

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/blocs/dashboard_bloc.dart';
import '../../shared/domain/entities/user.dart';

final List<RouteBase> dashboardRoutes = [
  GoRoute(
    path: '/dashboard',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;

      if (authState is AuthAuthenticated) {
        return BlocProvider<DashboardBloc>(
          create: (context) => GetIt.I<DashboardBloc>(),
          child: DashboardPage(
            userId: authState.user.id,
            userRole: authState.user.role.name,
            userName: authState.user.displayName,
            initialIsAvailable: authState.user.isAvailable ?? false,
            isTeacher: authState.user.guardianRole == GuardianRole.teacher,
          ),
        );
      }

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    },
  ),
];
