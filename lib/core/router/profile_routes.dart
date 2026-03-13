import 'package:esas_mobile/core/util/injection_container.dart';
import 'package:esas_mobile/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:esas_mobile/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/profile/presentation/pages/profile_page.dart';

final List<RouteBase> profileRoutes = [
  GoRoute(
    path: '/profile',
    name: 'profile',
    builder: (BuildContext context, GoRouterState state) {
      final authState = context.read<AuthBloc>().state;

      if (authState is AuthAuthenticated) {
        return BlocProvider<ProfileBloc>(
          create: (context) => sl<ProfileBloc>(),
          child: ProfilePage(userId: authState.user.id),
        );
      }
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    },
  ),
];
