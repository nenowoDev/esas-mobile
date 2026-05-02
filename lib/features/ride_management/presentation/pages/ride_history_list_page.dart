import 'package:esas_mobile/features/ride_management/domain/repositories/i_ride_history_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../shared/domain/entities/ride.dart';
import '../../../complaint/presentation/widgets/file_complaint_sheet.dart';
import '../bloc/ride_history/ride_history_bloc.dart';
import '../widgets/ride_history_card.dart';

class RideHistoryListPage extends StatefulWidget {
  final bool canFileComplaint;
  final String viewerName;

  const RideHistoryListPage({
    super.key,
    this.canFileComplaint = false,
    this.viewerName = '',
  });

  @override
  State<RideHistoryListPage> createState() => _RideHistoryListPageState();
}

class _RideHistoryListPageState extends State<RideHistoryListPage> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context
          .read<RideHistoryBloc>()
          .add(const RideHistoryNextPageRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      appBar: AppBar(
        title: const Text(
          'Ride History',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      body: BlocBuilder<RideHistoryBloc, RideHistoryState>(
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () async {
              context
                  .read<RideHistoryBloc>()
                  .add(const RideHistoryRefreshRequested());
              await context
                  .read<RideHistoryBloc>()
                  .stream
                  .firstWhere(
                    (s) => s.status == RideHistoryStatus.loaded ||
                        s.status == RideHistoryStatus.error,
                  );
            },
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: _FilterBar(
                    filter: state.filter,
                    onFilterChanged: (f) => context
                        .read<RideHistoryBloc>()
                        .add(RideHistoryFilterChanged(f)),
                  ),
                ),

                if (state.status == RideHistoryStatus.loading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.status == RideHistoryStatus.error)
                  SliverFillRemaining(
                    child: _ErrorView(
                      message: state.errorMessage ?? 'Something went wrong',
                      onRetry: () => context
                          .read<RideHistoryBloc>()
                          .add(const RideHistoryRefreshRequested()),
                    ),
                  )
                else if (state.rides.isEmpty)
                  SliverFillRemaining(
                    child: _EmptyView(theme: theme, cs: cs),
                  )
                else ...[
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final ride = state.rides[index];
                        final showComplaint = widget.canFileComplaint &&
                            ride.rideStatus == RideStatus.completed;
                        return RideHistoryCard(
                          ride: ride,
                          onTap: () =>
                              context.push('/ride-history/${ride.id}'),
                          onComplaint: showComplaint
                              ? () => FileComplaintSheet.show(
                                    context,
                                    ride: ride,
                                    parentId: state.uid ?? '',
                                    parentName: widget.viewerName,
                                  )
                              : null,
                        );
                      },
                      childCount: state.rides.length,
                    ),
                  ),

                  if (state.isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (!state.hasMore)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No more rides',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final RideHistoryFilter filter;
  final ValueChanged<RideHistoryFilter> onFilterChanged;

  const _FilterBar({required this.filter, required this.onFilterChanged});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          _FilterChip(
            label: 'All',
            selected: filter.status == null,
            onTap: () => onFilterChanged(filter.copyWith(clearStatus: true)),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Ongoing',
            selected: filter.status == RideStatus.open,
            onTap: () =>
                onFilterChanged(filter.copyWith(status: RideStatus.open)),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'Completed',
            selected: filter.status == RideStatus.completed,
            onTap: () =>
                onFilterChanged(filter.copyWith(status: RideStatus.completed)),
          ),

          const SizedBox(width: 16),
          VerticalDivider(width: 1, color: cs.outlineVariant),
          const SizedBox(width: 16),

          _DateRangeChip(
            filter: filter,
            onChanged: onFilterChanged,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? cs.onPrimary : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _DateRangeChip extends StatelessWidget {
  final RideHistoryFilter filter;
  final ValueChanged<RideHistoryFilter> onChanged;

  const _DateRangeChip({required this.filter, required this.onChanged});

  bool get _hasDateFilter => filter.fromDate != null || filter.toDate != null;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fmt = DateFormat('d MMM');

    String label = 'Date';
    if (filter.fromDate != null && filter.toDate != null) {
      label = '${fmt.format(filter.fromDate!)} – ${fmt.format(filter.toDate!)}';
    } else if (filter.fromDate != null) {
      label = 'From ${fmt.format(filter.fromDate!)}';
    } else if (filter.toDate != null) {
      label = 'Until ${fmt.format(filter.toDate!)}';
    }

    return GestureDetector(
      onTap: () async {
        final now = DateTime.now();
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2024),
          lastDate: now,
          initialDateRange: filter.fromDate != null && filter.toDate != null
              ? DateTimeRange(start: filter.fromDate!, end: filter.toDate!)
              : null,
        );
        if (range != null) {
          onChanged(
            filter.copyWith(fromDate: range.start, toDate: range.end),
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: _hasDateFilter ? cs.primary : cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 12,
              color:
                  _hasDateFilter ? cs.onPrimary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color:
                    _hasDateFilter ? cs.onPrimary : cs.onSurfaceVariant,
              ),
            ),
            if (_hasDateFilter) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => onChanged(
                  filter.copyWith(clearFromDate: true, clearToDate: true),
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: cs.onPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final ThemeData theme;
  final ColorScheme cs;

  const _EmptyView({required this.theme, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.history_rounded,
            size: 56,
            color: cs.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No rides found',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try adjusting your filters.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
