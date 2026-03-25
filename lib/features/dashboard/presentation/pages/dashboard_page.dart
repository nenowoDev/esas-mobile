import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../blocs/dashboard_bloc.dart';

class DrawerItemConfig {
  final String title;
  final IconData icon;
  final String routePath;

  const DrawerItemConfig({
    required this.title,
    required this.icon,
    required this.routePath,
  });
}

class WorkspaceActionConfig {
  final String label;
  final IconData icon;
  final String routePath;

  const WorkspaceActionConfig({
    required this.label,
    required this.icon,
    required this.routePath,
  });
}

class DashboardPage extends StatelessWidget {
  final String userId;
  final String userRole;
  final String userName;
  final bool initialIsAvailable;
  final bool isTeacher;

  const DashboardPage({
    super.key,
    required this.userId,
    required this.userRole,
    required this.userName,
    this.initialIsAvailable = false,
    this.isTeacher = false,
  });

  List<DrawerItemConfig> _getDrawerMenu() {
    return [
      const DrawerItemConfig(
        title: 'Dashboard Home',
        icon: Icons.dashboard_rounded,
        routePath: '/dashboard',
      ),
      const DrawerItemConfig(
        title: 'My Profile Panel',
        icon: Icons.account_circle_outlined,
        routePath: '/profile',
      ),
    ];
  }

  List<WorkspaceActionConfig> get _driverActions {
    return [
      const WorkspaceActionConfig(
        label: 'Ride Management',
        icon: Icons.assignment_outlined,
        routePath: '/ride-dispatch',
      ),

      const WorkspaceActionConfig(
        label: 'Ride History',
        icon: Icons.radar_outlined,
        routePath: '/ride-history',
      ),
    ];
  }

  List<WorkspaceActionConfig> _guardianActions(bool isTeacher) {
    return [
      const WorkspaceActionConfig(
        label: 'Book Ride',
        icon: Icons.add_location_alt_outlined,
        routePath: '/book-ride',
      ),
      const WorkspaceActionConfig(
        label: 'Ride History',
        icon: Icons.radar_outlined,
        routePath: '/ride-history',
      ),
      if (!isTeacher) ...[
        const WorkspaceActionConfig(
          label: 'Children Link',
          icon: Icons.face_2_outlined,
          routePath: '/my-children',
        ),
        const WorkspaceActionConfig(
          label: 'File Complaint',
          icon: Icons.report_gmailerrorred_outlined,
          routePath: '/file-complaint',
        ),
        const WorkspaceActionConfig(
          label: 'My Complaints',
          icon: Icons.fact_check_outlined,
          routePath: '/my-complaints',
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final menuItems = _getDrawerMenu();

    return PopScope(
      canPop:
          false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ESAS'),
          titleTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
          ),
        ),
        drawer: Drawer(
          child: Container(
            color: AppTheme.primaryBlue,
            child: SafeArea(
              child: Column(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      context.go(
                        '/profile',
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppTheme.accentYellow,
                            radius: 20,
                            child: Icon(
                              Icons.person,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  userName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  userRole.toUpperCase(),
                                  style: const TextStyle(
                                    color: AppTheme.accentYellow,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(color: Colors.white24, height: 1),
                  const SizedBox(height: 16),

                  ...menuItems.map((item) {
                    final bool isCurrentRoute =
                        GoRouterState.of(context).matchedLocation ==
                        item.routePath;

                    return ListTile(
                      selected: isCurrentRoute,
                      selectedTileColor: Colors.white10,
                      leading: Icon(
                        item.icon,
                        color: isCurrentRoute
                            ? AppTheme.accentYellow
                            : Colors.white70,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          color: isCurrentRoute
                              ? AppTheme.accentYellow
                              : Colors.white,
                          fontWeight: isCurrentRoute
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        if (isCurrentRoute) {
                          return;
                        }
                        context.go(
                          item.routePath,
                        );
                      },
                    );
                  }),
                  const Spacer(),
                  const Divider(color: Colors.white24, height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.logout_outlined,
                      color: Colors.white70,
                    ),
                    title: const Text(
                      'Terminate Session',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      context.read<AuthBloc>().add(AuthLogoutRequested());
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeroHeader(name: userName, role: userRole),
                const SizedBox(height: 20),
                _resolveDashboardWorkspace(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resolveDashboardWorkspace(BuildContext context) {
    return userRole.toLowerCase() == 'driver'
        ? _buildDriverWorkspace(context)
        : _buildGuardianWorkspace(context);
  }

  Widget _buildDriverWorkspace(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final activeRideId = user?.activeRideId;
    final hasActiveRide = activeRideId != null && activeRideId.isNotEmpty;
    final seats = user?.vehicleInfo?.seatCapacity;

    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final bool isAvailable = state is DashboardAvailabilityUpdateSuccess
            ? state.isAvailable
            : initialIsAvailable;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasActiveRide) ...[
              _ActiveRideBanner(
                onResume: () => context.push('/ride-dispatch'),
              ),
              const SizedBox(height: 16),
            ],

            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: isAvailable
                        ? Icons.wifi_tethering_rounded
                        : Icons.power_settings_new_rounded,
                    value: isAvailable ? 'Online' : 'Offline',
                    label: 'Duty status',
                    accent: isAvailable ? Colors.green.shade600 : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.event_seat_rounded,
                    value: seats != null ? '$seats' : '—',
                    label: 'Vehicle seats',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: const Text(
                  'Broadcast Availability',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  isAvailable
                      ? 'Waiting for incoming pooling matches…'
                      : 'Turn on to receive ride requests.',
                  style: const TextStyle(fontSize: 12),
                ),
                value: isAvailable,
                activeThumbColor: Colors.white,
                activeTrackColor: Colors.green.shade600,
                onChanged: (bool value) {
                  context.read<DashboardBloc>().add(
                        DashboardToggleAvailabilityRequested(isAvailable: value),
                      );
                },
              ),
            ),
            const SizedBox(height: 20),

            _ActionGrid(actions: _driverActions),
          ],
        );
      },
    );
  }

  Widget _buildGuardianWorkspace(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.accentYellow.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.accentYellow.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.accentYellow.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.directions_bus_filled_rounded,
                  color: AppTheme.primaryBlue,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  isTeacher
                      ? 'Book and track rides for your students.'
                      : "Book a ride or track your children's journeys.",
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _ActionGrid(actions: _guardianActions(isTeacher)),
      ],
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final String name;
  final String role;

  const _HeroHeader({required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryBlue, Color(0xFF152C66)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppTheme.accentYellow,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person_rounded, color: AppTheme.primaryBlue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ESAS · SDARY TRANSPORT',
                  style: TextStyle(
                    color: AppTheme.accentYellow,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Welcome back,',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.accentYellow.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.accentYellow.withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              role.toUpperCase(),
              style: const TextStyle(
                color: AppTheme.accentYellow,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveRideBanner extends StatelessWidget {
  final VoidCallback onResume;

  const _ActiveRideBanner({required this.onResume});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accentYellow.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accentYellow, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_car_filled_rounded,
              color: AppTheme.primaryBlue, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active ride in progress',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryBlue,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Tap resume to return to your live trip.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: onResume,
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? accent;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = accent ?? AppTheme.primaryBlue;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.accentYellow.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  final List<WorkspaceActionConfig> actions;

  const _ActionGrid({required this.actions});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: actions.map((action) {
        return _ActionCard(action: action);
      }).toList(),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final WorkspaceActionConfig action;

  const _ActionCard({required this.action});

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.of(context).size.width - 40 - 12) / 2;
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(action.routePath),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.accentYellow.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(action.icon, color: AppTheme.primaryBlue),
              ),
              const SizedBox(height: 10),
              Text(
                action.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
