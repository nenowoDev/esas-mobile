import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../features/auth/presentation/blocs/auth_bloc.dart';

import '../bloc/dispatch/ride_dispatch_bloc.dart';
import '../widgets/accepted_student_tile.dart';
import '../widgets/student_request_card.dart';

class RideDispatchPage extends StatelessWidget {
  const RideDispatchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<RideDispatchBloc, RideDispatchState>(
      listenWhen: (prev, curr) =>
          curr.status == RideDispatchStatus.navigating ||
          curr.status == RideDispatchStatus.released ||
          (prev.errorMessage != curr.errorMessage && curr.errorMessage != null),
      listener: (context, state) {
        if (state.status == RideDispatchStatus.navigating) {
          context.go('/active-ride');
        }
        if (state.status == RideDispatchStatus.released) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Request declined — no passengers left, ride closed.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.go('/dashboard');
        }
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: BlocBuilder<RideDispatchBloc, RideDispatchState>(
        builder: (context, state) {
          final authState = context.read<AuthBloc>().state;
          final driverId = authState is AuthAuthenticated
              ? authState.user.id
              : '';

          return Scaffold(
            appBar: AppBar(
              title: const Text(
                'Ride Dispatch',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(
                      '/dashboard',
                    ); 
                  }
                },
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.surface,
            body: _buildBody(context, state),
            floatingActionButton:
                state.status == RideDispatchStatus.ready ||
                    state.status == RideDispatchStatus.startingRide
                ? _StartRideFab(
                    canStart: state.canStartRide,
                    isLoading: state.status == RideDispatchStatus.startingRide,
                    onPressed: () => context.read<RideDispatchBloc>().add(
                      RideDispatchStartRidePressed(driverId: driverId),
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, RideDispatchState state) {
    switch (state.status) {
      case RideDispatchStatus.initial:
      case RideDispatchStatus.loading:
        return const _LoadingView();
      case RideDispatchStatus.error:
        return _ErrorView(message: state.errorMessage ?? 'Unknown error');
      default:
        return _DispatchView(state: state);
    }
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

class _DispatchView extends StatelessWidget {
  final RideDispatchState state;

  const _DispatchView({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 120,
          backgroundColor: colorScheme.surface,
          surfaceTintColor: colorScheme.surfaceTint,
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            title: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ride Dispatch',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  'Manage incoming requests',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CapacityCard(state: state),
                const SizedBox(height: 24),

                if (state.pendingStudents.isNotEmpty) ...[
                  _SectionHeader(
                    title: 'Incoming Requests',
                    count: state.pendingStudents.length,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  ...state.pendingStudents.map(
                    (student) => StudentRequestCard(
                      student: student,
                      isAccepting: state.acceptingStudentIds.contains(
                        student.studentId,
                      ),
                      isRejecting: state.rejectingStudentIds.contains(
                        student.studentId,
                      ),
                      isFull: state.isFull,
                      onAccept: () => context.read<RideDispatchBloc>().add(
                        RideDispatchStudentAccepted(
                          studentId: student.studentId,
                        ),
                      ),
                      onReject: () => context.read<RideDispatchBloc>().add(
                        RideDispatchStudentRejected(
                          studentId: student.studentId,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (state.acceptedStudents.isNotEmpty) ...[
                  _SectionHeader(
                    title: 'Accepted Passengers',
                    count: state.acceptedStudents.length,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  ...state.acceptedStudents.asMap().entries.map(
                    (entry) => AcceptedStudentTile(
                      student: entry.value,
                      sequenceNumber: entry.key + 1,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (state.pendingStudents.isEmpty &&
                    state.acceptedStudents.isEmpty)
                  _EmptyState(colorScheme: colorScheme),

                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CapacityCard extends StatelessWidget {
  final RideDispatchState state;

  const _CapacityCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final fillRatio = state.seatCapacity > 0
        ? state.passengerCount / state.seatCapacity
        : 0.0;

    final statusColor = state.isFull
        ? colorScheme.error
        : state.passengerCount > 0
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.airline_seat_recline_normal_rounded,
                size: 18,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Vehicle Capacity',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '${state.passengerCount} / ${state.seatCapacity}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fillRatio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(statusColor),
            ),
          ),
          if (state.isFull) ...[
            const SizedBox(height: 8),
            Text(
              'Vehicle is full — no more passengers can be accepted.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _StartRideFab extends StatelessWidget {
  final bool canStart;
  final bool isLoading;
  final VoidCallback onPressed;

  const _StartRideFab({
    required this.canStart,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: canStart ? 1.0 : 0.92,
      duration: const Duration(milliseconds: 200),
      child: FloatingActionButton.extended(
        onPressed: canStart ? onPressed : null,
        backgroundColor: canStart
            ? colorScheme.primary
            : colorScheme.surfaceContainerHighest,
        foregroundColor: canStart
            ? colorScheme.onPrimary
            : colorScheme.onSurfaceVariant,
        icon: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.onPrimary,
                ),
              )
            : const Icon(Icons.play_arrow_rounded),
        label: Text(
          isLoading ? 'Starting...' : 'Start Ride',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ColorScheme colorScheme;

  const _EmptyState({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 56,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'No requests yet',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Waiting for guardians to book a ride.',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
