import 'package:esas_mobile/features/ride_management/presentation/bloc/active_ride/active_ride_bloc.dart';
import 'package:flutter/material.dart';
import '../../../../shared/domain/entities/ride.dart';

class StopProgressionCard extends StatelessWidget {
  final RouteStop stop;
  final List<RideStudent> stopStudents;
  final Map<String, StudentActionStatus> studentActionMap;
  final bool isButtonLoading;

  final bool readOnly;

  final ValueChanged<RideStudent>? onStudentTap;
  final VoidCallback? onConfirmStop;

  const StopProgressionCard({
    super.key,
    required this.stop,
    required this.stopStudents,
    required this.studentActionMap,
    this.isButtonLoading = false,
    this.readOnly = false,
    this.onStudentTap,
    this.onConfirmStop,
  }) : assert(
         readOnly || (onStudentTap != null && onConfirmStop != null),
         'onStudentTap and onConfirmStop are required when readOnly is false',
       );

  bool get _isPickup => stop.type == StopType.pickup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final stopColor = _isPickup ? colorScheme.primary : colorScheme.tertiary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: stopColor.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _isPickup
                        ? colorScheme.primaryContainer.withValues(alpha: 0.25)
                        : colorScheme.tertiaryContainer.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    _isPickup ? 'PICKUP STOP' : 'DROP-OFF STOP',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: stopColor,
                    ),
                  ),
                ),
                const Spacer(),
                if (readOnly && stop.completedAt != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 12,
                          color: colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Completed',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    stop.plannedArrivalTime.toString(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              stop.addressLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 12),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
            const SizedBox(height: 12),

            Text(
              'PASSENGERS AT THIS LOCATION (${stopStudents.length})',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),

            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: stopStudents.length,
              itemBuilder: (context, index) {
                final s = stopStudents[index];
                final isRowLoading =
                    studentActionMap[s.studentId] ==
                    StudentActionStatus.loading;

                final needsPaymentPrompt =
                    s.payment.status != PaymentStatus.paid &&
                    ((_isPickup && s.tripDirection == TripDirection.toSchool) ||
                        (!_isPickup &&
                            s.tripDirection == TripDirection.fromSchool));

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: InkWell(
                    onTap: readOnly ? null : () => onStudentTap?.call(s),
                    borderRadius: BorderRadius.circular(14),
                    child: Ink(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: (!readOnly && needsPaymentPrompt)
                            ? Border.all(
                                color: colorScheme.error.withValues(alpha: 0.5),
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: stopColor.withValues(alpha: 0.1),
                            child: Text(
                              s.studentSnapshot.name.isNotEmpty
                                  ? s.studentSnapshot.name[0].toUpperCase()
                                  : 'S',
                              style: TextStyle(
                                color: stopColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.studentSnapshot.name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    decoration:
                                        s.studentStatus ==
                                            StudentRideStatus.cancelled
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  s.studentStatus == StudentRideStatus.cancelled
                                      ? 'Status: Cancelled'
                                      : 'Code: ${s.studentSnapshot.studentCode}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isRowLoading)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else if (s.studentStatus ==
                              StudentRideStatus.cancelled)
                            Icon(
                              Icons.cancel,
                              color: colorScheme.error,
                              size: 20,
                            )
                          else if (!readOnly && needsPaymentPrompt)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '\$ Cash Due',
                                style: TextStyle(
                                  color: colorScheme.onErrorContainer,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          else
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.4,
                              ),
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            if (!readOnly) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: stopColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: isButtonLoading ? null : onConfirmStop,
                  icon: isButtonLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _isPickup
                              ? Icons.group_add_rounded
                              : Icons.playlist_add_check_rounded,
                        ),
                  label: Text(
                    isButtonLoading
                        ? 'Processing Stop...'
                        : _isPickup
                        ? 'Confirm All Pickups Here'
                        : 'Confirm All Departures Here',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
