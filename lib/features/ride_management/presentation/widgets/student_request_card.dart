import 'package:flutter/material.dart';

import '../../../../shared/domain/entities/ride.dart';

class StudentRequestCard extends StatelessWidget {
  final RideStudent student;
  final bool isAccepting;
  final bool isRejecting;
  final bool isFull;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const StudentRequestCard({
    super.key,
    required this.student,
    required this.isAccepting,
    required this.isRejecting,
    required this.isFull,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isActioning = isAccepting || isRejecting;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                _Avatar(name: student.studentSnapshot.name, colorScheme: colorScheme),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.studentSnapshot.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        student.studentSnapshot.studentCode,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _RideTypeBadge(rideType: student.tripDirection.name, colorScheme: colorScheme),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            _LocationRow(
              icon: Icons.trip_origin_rounded,
              iconColor: colorScheme.primary,
              label: 'Pickup',
              address: student.pickupAddress,
            ),
            const SizedBox(height: 8),
            _LocationRow(
              icon: Icons.place_rounded,
              iconColor: colorScheme.error,
              label: 'Drop-off',
              address: student.dropOffAddress,
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: 'Reject',
                    isLoading: isRejecting,
                    isDisabled: isActioning,
                    style: _ActionButtonStyle.destructive,
                    onTap: onReject,
                    colorScheme: colorScheme,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionButton(
                    label: isFull ? 'Full' : 'Accept',
                    isLoading: isAccepting,
                    isDisabled: isActioning || isFull,
                    style: _ActionButtonStyle.primary,
                    onTap: onAccept,
                    colorScheme: colorScheme,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final ColorScheme colorScheme;

  const _Avatar({required this.name, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: 22,
      backgroundColor: colorScheme.primaryContainer,
      child: Text(
        initial,
        style: TextStyle(
          color: colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _RideTypeBadge extends StatelessWidget {
  final String rideType;
  final ColorScheme colorScheme;

  const _RideTypeBadge({required this.rideType, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final isToSchool = rideType == 'toSchool';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isToSchool
            ? colorScheme.primaryContainer
            : colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isToSchool ? Icons.school_rounded : Icons.home_rounded,
            size: 12,
            color: isToSchool
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            isToSchool ? 'To School' : 'To Home',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isToSchool
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String address;

  const _LocationRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$label  ',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: address,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

enum _ActionButtonStyle { primary, destructive }

class _ActionButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final bool isDisabled;
  final _ActionButtonStyle style;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  const _ActionButton({
    required this.label,
    required this.isLoading,
    required this.isDisabled,
    required this.style,
    required this.onTap,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final isPrimary = style == _ActionButtonStyle.primary;
    final bgColor = isDisabled
        ? colorScheme.surfaceContainerHighest
        : isPrimary
            ? colorScheme.primary
            : colorScheme.errorContainer;
    final fgColor = isDisabled
        ? colorScheme.onSurfaceVariant
        : isPrimary
            ? colorScheme.onPrimary
            : colorScheme.onErrorContainer;

    return AnimatedOpacity(
      opacity: isDisabled && !isLoading ? 0.5 : 1.0,
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: isDisabled ? null : onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(fgColor),
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      color: fgColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
