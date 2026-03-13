import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/ride_management/presentation/bloc/active_ride/active_ride_bloc.dart';
import '../../features/ride_management/presentation/bloc/dispatch/ride_dispatch_bloc.dart';
import '../../features/ride_management/presentation/pages/active_ride_page.dart';
import '../../features/ride_management/presentation/pages/ride_dispatch_page.dart';

final List<RouteBase> rideManagementRoutes = [
  GoRoute(
    path: '/ride-dispatch',
    builder: (context, state) => const _RideDispatchShell(),
  ),

  GoRoute(
    path: '/active-ride',
    builder: (context, state) => const _ActiveRideShell(),
  ),
];

class _RideDispatchShell extends StatefulWidget {
  const _RideDispatchShell();

  @override
  State<_RideDispatchShell> createState() => _RideDispatchShellState();
}

class _RideDispatchShellState extends State<_RideDispatchShell> {
  RideDispatchBloc? _dispatchBloc;
  ActiveRideBloc?   _activeRideBloc;
  String? _currentRideId;

  @override
  void dispose() {
    _dispatchBloc?.close();
    _activeRideBloc?.close();
    super.dispose();
  }

  void _ensureDispatchBloc(String rideId, int seatCapacity) {
    if (_currentRideId == rideId && _dispatchBloc != null) return;
    _dispatchBloc?.close();
    _activeRideBloc?.close();
    _activeRideBloc = null;
    _currentRideId = rideId;
    _dispatchBloc = GetIt.I<RideDispatchBloc>()
      ..add(RideDispatchStarted(rideId: rideId, seatCapacity: seatCapacity));
  }

  void _ensureActiveRideBloc(String rideId, String driverId) {
    if (_currentRideId == rideId && _activeRideBloc != null) return;
    _activeRideBloc?.close();
    _dispatchBloc?.close();
    _dispatchBloc = null;
    _currentRideId = rideId;
    _activeRideBloc = GetIt.I<ActiveRideBloc>()
      ..add(ActiveRideStarted(rideId: rideId, driverId: driverId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (authState is! AuthAuthenticated) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user        = authState.user;
        final activeRideId = user.activeRideId;
        final seatCapacity = user.vehicleInfo?.seatCapacity ?? 4;

        if (activeRideId == null || activeRideId.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Ride Dispatch')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox_rounded, size: 56,
                      color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  const Text('No active ride',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  const SizedBox(height: 8),
                  Text('Toggle your availability to start\nreceiving ride requests.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          );
        }

        if (_currentRideId == activeRideId && _activeRideBloc != null) {
          return BlocProvider<ActiveRideBloc>.value(
            value: _activeRideBloc!,
            child: const ActiveRidePage(),
          );
        }

        _ensureDispatchBloc(activeRideId, seatCapacity);

        return BlocProvider<RideDispatchBloc>.value(
          value: _dispatchBloc!,
          child: BlocListener<RideDispatchBloc, RideDispatchState>(
            listenWhen: (prev, curr) =>
                prev.status != curr.status ||
                prev.ride?.rideStatus != curr.ride?.rideStatus,
            listener: (context, dispatchState) {
              final ride = dispatchState.ride;
              if (ride != null &&
                  (ride.rideStatus == RideStatus.open ||
                   ride.rideStatus == RideStatus.full)) {
                _ensureActiveRideBloc(activeRideId, user.id);
                setState(() {});
              }

              if (dispatchState.status == RideDispatchStatus.navigating) {
                _ensureActiveRideBloc(activeRideId, user.id);
                setState(() {});
              }
            },
            child: const RideDispatchPage(),
          ),
        );
      },
    );
  }
}

class _ActiveRideShell extends StatefulWidget {
  const _ActiveRideShell();

  @override
  State<_ActiveRideShell> createState() => _ActiveRideShellState();
}

class _ActiveRideShellState extends State<_ActiveRideShell> {
  ActiveRideBloc? _bloc;
  String? _currentRideId;

  @override
  void dispose() {
    _bloc?.close();
    super.dispose();
  }

  void _ensureBloc(String rideId, String driverId) {
    if (_currentRideId == rideId && _bloc != null) return;
    _bloc?.close();
    _currentRideId = rideId;
    _bloc = GetIt.I<ActiveRideBloc>()
      ..add(ActiveRideStarted(rideId: rideId, driverId: driverId));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (authState is! AuthAuthenticated) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = authState.user;
        final activeRideId = user.activeRideId;

        if (activeRideId == null || activeRideId.isEmpty) {
          return const Scaffold(body: Center(child: Text('No active ride found.')));
        }

        _ensureBloc(activeRideId, user.id);

        return BlocProvider<ActiveRideBloc>.value(
          value: _bloc!,
          child: const ActiveRidePage(),
        );
      },
    );
  }
}
