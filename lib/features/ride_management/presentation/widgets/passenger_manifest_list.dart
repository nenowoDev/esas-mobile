import 'package:flutter/material.dart';

import '../../../../shared/domain/entities/ride.dart';

class PassengerManifestList extends StatelessWidget {
  final List<RideStudent> activeStudents;
  final List<RideStudent> completedStudents;

  final bool readOnly;

  const PassengerManifestList({
    super.key,
    required this.activeStudents,
    required this.completedStudents,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (activeStudents.isEmpty && completedStudents.isEmpty) {
      return Center(
        child: Text(
          'No passengers',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        if (activeStudents.isNotEmpty) ...[
          _SectionHeader(
            label: 'ACTIVE (${activeStudents.length})',
            theme: theme,
          ),
          ...activeStudents.map(
            (s) => _PassengerTile(
              student: s,
              theme: theme,
              readOnly: readOnly,
            ),
          ),
        ],
        if (completedStudents.isNotEmpty) ...[
          if (activeStudents.isNotEmpty) const SizedBox(height: 12),
          _SectionHeader(
            label: 'COMPLETED (${completedStudents.length})',
            theme: theme,
          ),
          ...completedStudents.map(
            (s) => _CompletedTile(student: s, theme: theme),
          ),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final ThemeData theme;

  const _SectionHeader({required this.label, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _PassengerTile extends StatelessWidget {
  final RideStudent student;
  final ThemeData theme;
  final bool readOnly;

  const _PassengerTile({
    required this.student,
    required this.theme,
    required this.readOnly,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    final isPickedUp = student.studentStatus == StudentRideStatus.pickedUp;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
            child: Text(
              student.studentSnapshot.name.isNotEmpty
                  ? student.studentSnapshot.name[0].toUpperCase()
                  : 'S',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.studentSnapshot.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  student.studentSnapshot.studentCode,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          _StatusChip(status: student.studentStatus, colorScheme: colorScheme),
          if (!readOnly && isPickedUp) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.directions_bus_rounded,
              size: 16,
              color: colorScheme.primary,
            ),
          ],
        ],
      ),
    );
  }
}

class _CompletedTile extends StatelessWidget {
  final RideStudent student;
  final ThemeData theme;

  const _CompletedTile({required this.student, required this.theme});

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    final isCancelled =
        student.studentStatus == StudentRideStatus.cancelled ||
        student.studentStatus == StudentRideStatus.rejected;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colorScheme.surfaceContainerHighest,
            child: Text(
              student.studentSnapshot.name.isNotEmpty
                  ? student.studentSnapshot.name[0].toUpperCase()
                  : 'S',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.studentSnapshot.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isCancelled
                        ? colorScheme.onSurfaceVariant
                        : null,
                    decoration:
                        isCancelled ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  student.studentSnapshot.studentCode,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          _StatusChip(status: student.studentStatus, colorScheme: colorScheme),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final StudentRideStatus status;
  final ColorScheme colorScheme;

  const _StatusChip({required this.status, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      StudentRideStatus.accepted => (
          'Waiting',
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer,
        ),
      StudentRideStatus.pickedUp => (
          'On Board',
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      StudentRideStatus.droppedOff => (
          'Dropped Off',
          colorScheme.tertiaryContainer,
          colorScheme.onTertiaryContainer,
        ),
      StudentRideStatus.cancelled => (
          'Cancelled',
          colorScheme.errorContainer,
          colorScheme.onErrorContainer,
        ),
      StudentRideStatus.rejected => (
          'Rejected',
          colorScheme.errorContainer,
          colorScheme.onErrorContainer,
        ),
      _ => (
          status.name,
          colorScheme.surfaceContainerHighest,
          colorScheme.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
