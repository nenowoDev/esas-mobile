import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/ride_management/domain/repositories/i_ride_history_repository.dart';
import '../../features/ride_management/presentation/bloc/ride_history/ride_history_bloc.dart';
import '../../features/ride_management/presentation/bloc/ride_tracking/ride_tracking_bloc.dart';
import '../../features/ride_management/presentation/pages/ride_history_list_page.dart';
import '../../features/ride_management/presentation/pages/ride_tracking_page.dart';
import '../../shared/domain/entities/user.dart';

final List<RouteBase> rideHistoryRoutes = [
  GoRoute(
    path: '/ride-history',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;
      if (authState is! AuthAuthenticated) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }

      final user = authState.user;
      final role = user.role == UserRole.driver
          ? HistoryQueryRole.driver
          : HistoryQueryRole.guardian;
      final isParent = user.role == UserRole.guardian &&
          user.guardianRole == GuardianRole.parent;

      return BlocProvider<RideHistoryBloc>(
        create: (_) => GetIt.I<RideHistoryBloc>()
          ..add(RideHistoryStarted(uid: user.id, role: role)),
        child: RideHistoryListPage(
          canFileComplaint: isParent,
          viewerName: user.displayName,
        ),
      );
    },
  ),

  GoRoute(
    path: '/ride-history/:rideId',
    builder: (context, routerState) {
      final rideId = routerState.pathParameters['rideId']!;

      final authState = context.read<AuthBloc>().state;
      if (authState is! AuthAuthenticated) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }

      final user = authState.user;
      final role = user.role == UserRole.driver
          ? HistoryQueryRole.driver
          : HistoryQueryRole.guardian;
      final isParent = user.role == UserRole.guardian &&
          user.guardianRole == GuardianRole.parent;

      return BlocProvider<RideTrackingBloc>(
        create: (_) => GetIt.I<RideTrackingBloc>()
          ..add(RideTrackingStarted(
            rideId: rideId,
            viewerUid: user.id,
            viewerRole: role,
          )),
        child: RideTrackingPage(
          canFileComplaint: isParent,
          viewerName: user.displayName,
        ),
      );
    },
  ),
];
