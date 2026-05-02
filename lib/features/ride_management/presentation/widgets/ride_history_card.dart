import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/domain/entities/ride.dart';

class RideHistoryCard extends StatelessWidget {
  final Ride ride;
  final VoidCallback onTap;

  final VoidCallback? onComplaint;

  const RideHistoryCard({
    super.key,
    required this.ride,
    required this.onTap,
    this.onComplaint,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final isOngoing = ride.rideStatus == RideStatus.open ||
        ride.rideStatus == RideStatus.full;
    final isCompleted = ride.rideStatus == RideStatus.completed;

    final statusColor = isOngoing
        ? Colors.green.shade600
        : isCompleted
            ? cs.primary
            : cs.onSurfaceVariant;

    final statusLabel = switch (ride.rideStatus) {
      RideStatus.open => 'Ongoing',
      RideStatus.full => 'Ongoing · Full',
      RideStatus.completed => 'Completed',
      RideStatus.pending => 'Pending',
    };

    final dateStr = DateFormat('d MMM yyyy, h:mm a').format(ride.createdAt);

    final stops = [...ride.stopOrder]
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));
    final stopCount = stops.length;
    final completedStops = stops.where((s) => s.completedAt != null).length;

    final TripDirection? direction =
        stops.isNotEmpty ? stops.first.tripDirection : null;
    final int passengerCount =
        stops.expand((s) => s.studentIds).toSet().length;
    final String? originLabel =
        stops.isNotEmpty ? stops.first.addressLabel : null;
    final String? destLabel =
        stops.isNotEmpty ? stops.last.addressLabel : null;
    final Duration? duration = ride.endedAt?.difference(ride.createdAt);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isOngoing
                ? Colors.green.withValues(alpha: 0.4)
                : cs.outlineVariant.withValues(alpha: 0.5),
            width: isOngoing ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isOngoing)
                          _PulseDot(color: statusColor)
                        else
                          Icon(
                            isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            size: 11,
                            color: statusColor,
                          ),
                        const SizedBox(width: 5),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    dateStr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: cs.primaryContainer,
                    child: Text(
                      ride.driverSnapshot.displayName.isNotEmpty
                          ? ride.driverSnapshot.displayName[0].toUpperCase()
                          : 'D',
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ride.driverSnapshot.displayName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${ride.driverSnapshot.vehicleInfo.vehicleNo} · '
                          '${ride.driverSnapshot.vehicleInfo.model}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Divider(
                height: 1,
                color: cs.outlineVariant.withValues(alpha: 0.4),
              ),

              const SizedBox(height: 12),

              if (originLabel != null && destLabel != null) ...[
                Row(
                  children: [
                    Icon(Icons.trip_origin_rounded, size: 12, color: cs.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        originLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Icon(Icons.place_rounded, size: 12, color: cs.error),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        destLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (direction != null)
                    _MetaChip(
                      icon: direction == TripDirection.toSchool
                          ? Icons.school_rounded
                          : Icons.home_rounded,
                      label: direction == TripDirection.toSchool
                          ? 'To School'
                          : 'To Home',
                    ),
                  _MetaChip(
                    icon: Icons.people_alt_rounded,
                    label:
                        '$passengerCount passenger${passengerCount == 1 ? '' : 's'}',
                  ),
                  if (duration != null)
                    _MetaChip(
                      icon: Icons.timer_outlined,
                      label: _formatRideDuration(duration),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Icon(
                    Icons.route_rounded,
                    size: 15,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$completedStops / $stopCount stops completed',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),

              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: stopCount > 0 ? completedStops / stopCount : 0,
                  minHeight: 4,
                  backgroundColor: cs.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(
                    isCompleted ? cs.primary : statusColor,
                  ),
                ),
              ),

              if (onComplaint != null) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onComplaint,
                    icon: const Icon(
                      Icons.report_gmailerrorred_outlined,
                      size: 16,
                    ),
                    label: const Text('File Complaint'),
                    style: TextButton.styleFrom(foregroundColor: cs.error),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _formatRideDuration(Duration d) {
  if (d.inMinutes < 1) return '<1 min';
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: cs.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  final Color color;

  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
