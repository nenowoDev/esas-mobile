import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/domain/entities/ride.dart';
import '../../../ride_management/presentation/bloc/ride_history/ride_history_bloc.dart';
import '../../../ride_management/presentation/widgets/ride_history_card.dart';
import '../widgets/file_complaint_sheet.dart';

class FileComplaintPickerPage extends StatelessWidget {
  final String parentId;
  final String parentName;

  const FileComplaintPickerPage({
    super.key,
    required this.parentId,
    required this.parentName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text(
          'Select a Ride to Report',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: BlocBuilder<RideHistoryBloc, RideHistoryState>(
        builder: (context, state) {
          if (state.status == RideHistoryStatus.loading ||
              state.status == RideHistoryStatus.initial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == RideHistoryStatus.error) {
            return Center(
              child: Text(state.errorMessage ?? 'Something went wrong'),
            );
          }

          final completed = state.rides
              .where((r) => r.rideStatus == RideStatus.completed)
              .toList();

          if (completed.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox_rounded,
                    size: 56,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No completed rides to report',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: completed.length,
            itemBuilder: (context, index) {
              final ride = completed[index];
              return RideHistoryCard(
                ride: ride,
                onTap: () => FileComplaintSheet.show(
                  context,
                  ride: ride,
                  parentId: parentId,
                  parentName: parentName,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
