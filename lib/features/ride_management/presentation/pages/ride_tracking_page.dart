import 'package:esas_mobile/shared/data/models/location_log_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../../core/util/injection_container.dart';
import '../../../../shared/domain/entities/ride.dart';
import '../../../../shared/domain/services/route_service.dart';
import '../../../complaint/presentation/widgets/file_complaint_sheet.dart';
import '../bloc/ride_tracking/ride_tracking_bloc.dart';
import '../widgets/passenger_manifest_list.dart';
import '../widgets/ride_map_view.dart';
import '../widgets/stop_progression_card.dart';

class RideTrackingPage extends StatelessWidget {
  final bool canFileComplaint;
  final String viewerName;

  const RideTrackingPage({
    super.key,
    this.canFileComplaint = false,
    this.viewerName = '',
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RideTrackingBloc, RideTrackingState>(
      buildWhen: (p, c) =>
          p.status != c.status ||
          p.mode != c.mode ||
          p.ride != c.ride ||
          p.students != c.students ||
          p.viewerUid != c.viewerUid ||
          p.replayStatus != c.replayStatus ||
          p.cameraLockedToDriver != c.cameraLockedToDriver ||
          p.errorMessage != c.errorMessage ||
          p.liveTrail != c.liveTrail ||
          p.locationHistory != c.locationHistory,
      builder: (context, state) {
        if (state.status == RideTrackingStatus.loading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (state.status == RideTrackingStatus.error) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Text(state.errorMessage ?? 'An error occurred'),
            ),
          );
        }

        final censoredIds = state.students
            .where((s) => s.pickupLocation.latitude == 0 &&
                s.pickupLocation.longitude == 0)
            .map((s) => s.studentId)
            .toSet();

        final isDriver = state.viewerUid != null &&
            state.ride?.driverId == state.viewerUid;

        final stops = isDriver
            ? (state.ride?.stopOrder ?? <RouteStop>[])
            : state.relevantStops;

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Positioned.fill(
                child: BlocBuilder<RideTrackingBloc, RideTrackingState>(
                  builder: (context, mapState) => RideMapView(
                    driverLat: mapState.mapDriverLat,
                    driverLng: mapState.mapDriverLng,
                    driverHeading: mapState.mapDriverHeading,
                    stopOrder: stops,
                    censoredStudentIds: censoredIds,
                    visibleTrail: mapState.visibleTrail,
                    showPolyline: true,
                    cameraLockedToDriver: mapState.cameraLockedToDriver,
                    // Live road route only; a completed-ride replay has no
                    // "remaining" route to fetch.
                    routeService: mapState.mode == RideTrackingMode.live
                        ? sl<RouteService>()
                        : null,
                  ),
                ),
              ),

              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _TopBar(state: state),
              ),

              Positioned.fill(
                child: DraggableScrollableSheet(
                  initialChildSize: 0.32,
                  minChildSize: 0.12,
                  maxChildSize: 0.80,
                  snap: true,
                  builder: (context, scrollController) {
                    return Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 10,
                            offset: Offset(0, -2),
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        controller: scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Center(
                              child: Container(
                                margin: const EdgeInsets.only(
                                  top: 10,
                                  bottom: 12,
                                ),
                                width: 36,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),

                            if (state.ride?.youtubeUrl != null)
                              _VideoSection(
                                watchableUrl: state.ride!.youtubeUrl!,
                                isLive: state.mode == RideTrackingMode.live,
                              ),

                            if (state.mode == RideTrackingMode.historical)
                              BlocBuilder<RideTrackingBloc, RideTrackingState>(
                                builder: (context, rs) => _ReplayControls(
                                  state: rs,
                                  locationHistory: rs.replayHistory,
                                ),
                              ),

                            if (canFileComplaint &&
                                state.ride?.rideStatus ==
                                    RideStatus.completed &&
                                state.ride != null)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 8),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => FileComplaintSheet.show(
                                      context,
                                      ride: state.ride!,
                                      parentId: state.viewerUid ?? '',
                                      parentName: viewerName,
                                    ),
                                    icon: const Icon(
                                      Icons.report_gmailerrorred_outlined,
                                    ),
                                    label: const Text('File Complaint'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor:
                                          Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ),
                              ),

                            if (stops.isNotEmpty)
                              _StopList(
                                stops: stops,
                                students: state.students,
                              ),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: PassengerManifestList(
                                activeStudents: state.students
                                    .where((s) =>
                                        s.studentStatus ==
                                            StudentRideStatus.accepted ||
                                        s.studentStatus ==
                                            StudentRideStatus.pickedUp)
                                    .toList(),
                                completedStudents: state.students
                                    .where((s) =>
                                        s.studentStatus ==
                                            StudentRideStatus.droppedOff ||
                                        s.studentStatus ==
                                            StudentRideStatus.cancelled ||
                                        s.studentStatus ==
                                            StudentRideStatus.rejected)
                                    .toList(),
                                readOnly: true,
                              ),
                            ),

                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  final RideTrackingState state;

  const _TopBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final isLive = state.mode == RideTrackingMode.live;

    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 12,
        left: 16,
        right: 16,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black54, Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isLive ? Colors.red : Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLive) ...[
                  _PulseDot(),
                  const SizedBox(width: 5),
                ],
                Icon(
                  isLive ? Icons.sensors_rounded : Icons.history_rounded,
                  color: Colors.white,
                  size: 12,
                ),
                const SizedBox(width: 4),
                Text(
                  isLive ? 'LIVE' : 'HISTORY',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          _CameraLockButton(locked: state.cameraLockedToDriver),
        ],
      ),
    );
  }
}

class _CameraLockButton extends StatelessWidget {
  final bool locked;

  const _CameraLockButton({required this.locked});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context
          .read<RideTrackingBloc>()
          .add(const RideTrackingCameraLockToggled()),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: locked ? Colors.blue.shade700 : Colors.black54,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              locked ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
              color: Colors.white,
              size: 13,
            ),
            const SizedBox(width: 5),
            Text(
              locked ? 'Locked' : 'Free',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplayControls extends StatelessWidget {
  final RideTrackingState state;
  final List<LocationLogEntry> locationHistory;

  const _ReplayControls({
    required this.state,
    required this.locationHistory,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bloc = context.read<RideTrackingBloc>();

    final spanMs = locationHistory.length >= 2
        ? locationHistory.last.timestamp
            .difference(locationHistory.first.timestamp)
            .inMilliseconds
        : 0;
    final progress = state.replayProgress.clamp(0.0, 1.0);
    final elapsedMs = (spanMs * progress).round();

    final isPlaying = state.replayStatus == ReplayStatus.playing;
    final isDone = state.replayStatus == ReplayStatus.done;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.replay_rounded, size: 16, color: cs.primary),
              const SizedBox(width: 6),
              Text(
                'Route Replay',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${_fmtClock(elapsedMs)} / ${_fmtClock(spanMs)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: progress,
              onChanged: (v) =>
                  bloc.add(RideTrackingReplaySeeked(v)),
            ),
          ),

          const SizedBox(height: 4),

          Row(
            children: [
              _ControlButton(
                icon: Icons.skip_previous_rounded,
                onTap: () => bloc.add(const RideTrackingReplayReset()),
              ),
              const SizedBox(width: 8),
              _ControlButton(
                icon: isPlaying
                    ? Icons.pause_rounded
                    : isDone
                        ? Icons.replay_rounded
                        : Icons.play_arrow_rounded,
                primary: true,
                onTap: () {
                  if (isPlaying) {
                    bloc.add(const RideTrackingReplayPaused());
                  } else {
                    bloc.add(const RideTrackingReplayStarted());
                  }
                },
              ),

              const Spacer(),

              Text(
                '${state.replaySpeed}×',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 140,
                child: Slider(
                  value: _speedToSlider(state.replaySpeed),
                  min: 0,
                  max: 4,
                  divisions: 4,
                  onChanged: (v) => bloc.add(
                    RideTrackingReplaySpeedChanged(_sliderToSpeed(v)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtClock(int ms) {
    final totalSec = (ms / 1000).round();
    final m = totalSec ~/ 60;
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  double _sliderToSpeed(double v) {
    return [0.5, 1.0, 2.0, 4.0, 8.0][v.round().clamp(0, 4)];
  }

  double _speedToSlider(double speed) {
    const speeds = [0.5, 1.0, 2.0, 4.0, 8.0];
    return speeds.indexOf(speed).toDouble().clamp(0, 4);
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final bool primary;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: primary ? 44 : 36,
        height: primary ? 44 : 36,
        decoration: BoxDecoration(
          color: primary ? cs.primary : cs.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: primary ? 22 : 18,
          color: primary ? cs.onPrimary : cs.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _StopList extends StatelessWidget {
  final List<RouteStop> stops;
  final List<RideStudent> students;

  const _StopList({required this.stops, required this.students});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            'ITINERARY',
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        ...stops.map((stop) {
          final stopStudents = students
              .where((s) => stop.studentIds.contains(s.studentId))
              .toList();

          return StopProgressionCard(
            stop: stop,
            stopStudents: stopStudents,
            studentActionMap: const {},
            readOnly: true,
          );
        }),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _PulseDot extends StatefulWidget {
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
    _anim = Tween<double>(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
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
      child: const CircleAvatar(
        radius: 4,
        backgroundColor: Colors.white,
      ),
    );
  }
}

class _VideoSection extends StatefulWidget {
  final String watchableUrl;
  final bool isLive;

  const _VideoSection({required this.watchableUrl, required this.isLive});

  @override
  State<_VideoSection> createState() => _VideoSectionState();
}

class _VideoSectionState extends State<_VideoSection> {
  YoutubePlayerController? _controller;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    final videoId = YoutubePlayer.convertUrlToId(widget.watchableUrl);
    if (videoId != null) {
      _controller = YoutubePlayerController(
        initialVideoId: videoId,
        flags: YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          isLive: widget.isLive,
          forceHD: false,
          enableCaption: false,
        ),
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_controller == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.play_circle_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    widget.isLive ? 'Live Stream' : 'Stream Recording',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),

          if (_expanded)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: YoutubePlayer(
                controller: _controller!,

              ),
            ),
        ],
      ),
    );
  }
}
