import 'package:flutter/material.dart';

import '../../../../shared/domain/entities/ride.dart';
import 'student_request_card.dart';

class IncomingRequestPanel extends StatelessWidget {
  final List<RideStudent> pendingStudents;
  final Set<String> acceptingIds;
  final Set<String> rejectingIds;
  final bool isFull;
  final void Function(String studentId) onAccept;
  final void Function(String studentId) onReject;

  const IncomingRequestPanel({
    super.key,
    required this.pendingStudents,
    required this.acceptingIds,
    required this.rejectingIds,
    required this.isFull,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (pendingStudents.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_active_rounded,
                            size: 12,
                            color: colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pendingStudents.length} New Request${pendingStudents.length > 1 ? 's' : ''}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (isFull)
                      Text(
                        'Vehicle Full',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: pendingStudents.length,
              itemBuilder: (context, index) {
                final student = pendingStudents[index];
                return StudentRequestCard(
                  student: student,
                  isAccepting: acceptingIds.contains(student.studentId),
                  isRejecting: rejectingIds.contains(student.studentId),
                  isFull: isFull,
                  onAccept: () => onAccept(student.studentId),
                  onReject: () => onReject(student.studentId),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
