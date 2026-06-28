import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:rtmp_broadcaster/camera.dart';

import '../../../../core/util/injection_container.dart';
import '../../../../shared/domain/entities/ride.dart';
import '../../../../shared/domain/services/route_service.dart';
import '../bloc/active_ride/active_ride_bloc.dart';
import '../widgets/incoming_request_panel.dart';
import '../widgets/passenger_manifest_list.dart';
import '../widgets/payment_confirm_sheet.dart';
import '../widgets/ride_map_view.dart';
import '../widgets/rtmp_stream_button.dart';
import '../widgets/stop_progression_card.dart';

class ActiveRidePage extends StatefulWidget {
  const ActiveRidePage({super.key});

  @override
  State<ActiveRidePage> createState() => _ActiveRidePageState();
}

class _ActiveRidePageState extends State<ActiveRidePage>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  bool _cameraInitialized = false;
  bool _cameraVisible = true;
  bool _isRtmpStreaming = false;
  bool _switchingCamera = false;
  CameraLensDirection _lensDirection = CameraLensDirection.back;

  bool _hasArrivedAtCurrentStop = false;
  bool _cameraLocked = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      debugPrint('[CAMERA] Fetching available cameras...');
      final cameras = await availableCameras();
      debugPrint('[CAMERA] Found ${cameras.length} cameras: ${cameras.map((c) => '${c.name}(${c.lensDirection?.name})').join(', ')}');
      if (cameras.isEmpty) {
        debugPrint('[CAMERA] No cameras available — aborting init');
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == _lensDirection,
        orElse: () => cameras.first,
      );
      debugPrint('[CAMERA] Selected camera: ${camera.name} (${camera.lensDirection?.name})');
      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: true,
      );
      debugPrint('[CAMERA] Initializing CameraController...');
      await _cameraController!.initialize();
      debugPrint('[CAMERA] CameraController initialized ✅  value=${_cameraController!.value}');
      if (mounted) setState(() => _cameraInitialized = true);
    } catch (e, st) {
      debugPrint('[CAMERA] ❌ Init error: $e\n$st');
    }
  }

@override
void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
  final controller = _cameraController;

  if (controller == null || !(controller.value.isInitialized ?? false)) {
    return;
  }

  if (lifecycle == AppLifecycleState.inactive) {
    if (_isRtmpStreaming) _stopRtmpStream(notifyBloc: true);
    
    controller.dispose(); 
    
    if (mounted) setState(() => _cameraInitialized = false);
  } else if (lifecycle == AppLifecycleState.resumed) {
    _initCamera();
  }
}

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isRtmpStreaming) {
      _cameraController?.stopVideoStreaming().catchError((_) {});
    }
    _cameraController?.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  Future<void> _startRtmpStream() async {
    final bloc = context.read<ActiveRideBloc>();
    final rtmpUrl = bloc.state.rtmpUrl;

    debugPrint('[RTMP] ── _startRtmpStream called ──────────────────────');
    debugPrint('[RTMP] rtmpUrl from state: $rtmpUrl');
    debugPrint('[RTMP] _cameraController == null: ${_cameraController == null}');
    debugPrint('[RTMP] _cameraInitialized: $_cameraInitialized');
    debugPrint('[RTMP] _isRtmpStreaming: $_isRtmpStreaming');
    if (_cameraController != null) {
      debugPrint('[RTMP] controller.value.isInitialized: ${_cameraController!.value.isInitialized}');
      debugPrint('[RTMP] controller.value.isStreamingVideoRtmp: ${_cameraController!.value.isStreamingVideoRtmp}');
    }

    if (rtmpUrl == null) { _showSnack('Stream URL not available.'); return; }
    if (_cameraController == null || !_cameraInitialized) { _showSnack('Camera not ready.'); return; }
    if (_isRtmpStreaming) {
      debugPrint('[RTMP] Already streaming — ignoring tap');
      return;
    }
    try {
      debugPrint('[RTMP] Calling controller.startVideoStreaming("$rtmpUrl")...');
      await _cameraController!.startVideoStreaming(rtmpUrl);
      debugPrint('[RTMP] ✅ startVideoStreaming completed');
      setState(() => _isRtmpStreaming = true);
      bloc.add(const ActiveRideStreamStartPressed());
    } catch (e, st) {
      debugPrint('[RTMP] ❌ startVideoStreaming failed: $e\n$st');
      _showSnack('Failed to start stream: $e');
    }
  }

  Future<void> _stopRtmpStream({bool notifyBloc = false}) async {
    if (!_isRtmpStreaming) return;
    try {
      await _cameraController?.stopVideoStreaming();
    } catch (e) {
      debugPrint('[RTMP] Stop error: $e');
    } finally {
      if (mounted) setState(() => _isRtmpStreaming = false);
      if (notifyBloc && mounted) {
        context.read<ActiveRideBloc>().add(const ActiveRideStreamStopPressed());
      }
      debugPrint('[RTMP] Stopped');
    }
  }

  Future<void> _switchCamera() async {
    if (_switchingCamera || _cameraController == null) return;
    setState(() => _switchingCamera = true);

    final wasStreaming = _isRtmpStreaming;
    final rtmpUrl = context.read<ActiveRideBloc>().state.rtmpUrl;

    try {
      if (wasStreaming) {
        try {
          await _cameraController?.stopVideoStreaming();
        } catch (e) {
          debugPrint('[CAMERA] stop stream before switch failed: $e');
        }
      }
      await _cameraController?.dispose();
      _cameraController = null;
      if (mounted) {
        setState(() {
          _cameraInitialized = false;
          _isRtmpStreaming = false;
        });
      }

      _lensDirection = _lensDirection == CameraLensDirection.back
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      await _initCamera();

      if (wasStreaming &&
          rtmpUrl != null &&
          _cameraController != null &&
          _cameraInitialized) {
        try {
          await _cameraController!.startVideoStreaming(rtmpUrl);
          if (mounted) setState(() => _isRtmpStreaming = true);
        } catch (e, st) {
          debugPrint('[CAMERA] resume stream after switch failed: $e\n$st');
          _showSnack('Failed to resume stream on the new camera.');
        }
      }
    } finally {
      if (mounted) setState(() => _switchingCamera = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ActiveRideBloc, ActiveRideState>(
          listenWhen: (prev, curr) =>
              curr.status == ActiveRideStatus.completed ||
              (prev.errorMessage != curr.errorMessage && curr.errorMessage != null),
          listener: (context, state) {
            if (state.status == ActiveRideStatus.completed) {
              _stopRtmpStream();
              context.go('/dashboard');
            }
            if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Theme.of(context).colorScheme.error,
                behavior: SnackBarBehavior.floating,
              ));
            }
          },
        ),
        BlocListener<ActiveRideBloc, ActiveRideState>(
          listenWhen: (prev, curr) =>
              prev.currentStop?.sequenceOrder != curr.currentStop?.sequenceOrder,
          listener: (context, state) {
            setState(() { _hasArrivedAtCurrentStop = false; });
          },
        ),
        BlocListener<ActiveRideBloc, ActiveRideState>(
          listenWhen: (prev, curr) => prev.isStreaming != curr.isStreaming,
          listener: (context, state) {
            if (!state.isStreaming && _isRtmpStreaming) {
              _stopRtmpStream(notifyBloc: false);
            }
          },
        ),
      ],
      child: BlocBuilder<ActiveRideBloc, ActiveRideState>(
        builder: (context, state) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              children: [
                Positioned.fill(
                  child: RideMapView(
                    driverLat: state.currentLat,
                    driverLng: state.currentLng,
                    driverHeading: state.currentHeading,
                    stopOrder: state.ride?.stopOrder ?? const [],
                    visibleTrail: const [],
                    showPolyline: true,
                    cameraLockedToDriver: _cameraLocked,
                    routeService: sl<RouteService>(),
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 70,
                  left: 16,
                  child: _CameraLockButton(
                    locked: _cameraLocked,
                    onTap: () => setState(() => _cameraLocked = !_cameraLocked),
                  ),
                ),
                if (_cameraVisible)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 60,
                    right: 16,
                    child: _FloatingCameraPIP(
                      controller: _cameraController,
                      isInitialized: _cameraInitialized,
                      isStreaming: _isRtmpStreaming,
                      onHide: () => setState(() => _cameraVisible = false),
                    ),
                  ),
                Positioned.fill(
                  child: DraggableScrollableSheet(
                    initialChildSize: 0.38,
                    minChildSize: 0.15,
                    maxChildSize: 0.85,
                    snap: true,
                    builder: (context, scrollController) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, -2))],
                        ),
                        child: SingleChildScrollView(
                          controller: scrollController,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  margin: const EdgeInsets.only(top: 10, bottom: 12),
                                  width: 36, height: 4,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.outlineVariant,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                              _buildItinerary(context, state),
                              const SizedBox(height: 120),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 0, left: 0, right: 0,
                  child: Container(
                    padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top, bottom: 12),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.black54, Colors.transparent],
                      ),
                    ),
                    child: _TopBar(
                      state: state,
                      isRtmpStreaming: _isRtmpStreaming,
                      cameraVisible: _cameraVisible,
                      onToggleCamera: () => setState(() => _cameraVisible = !_cameraVisible),
                      onStartStream: _startRtmpStream,
                      onStopStream: () => _stopRtmpStream(notifyBloc: true),
                      onSwitchCamera: _switchCamera,
                    ),
                  ),
                ),
                if (state.pendingStudents.isNotEmpty)
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: _buildIncomingPanel(context, state),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildItinerary(BuildContext context, ActiveRideState state) {
    final theme = Theme.of(context);
    final nextStop = state.currentStop;
    if (nextStop == null) return _AllDoneCard(state: state);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text('Current Itinerary Target',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700, color: theme.colorScheme.onSurfaceVariant)),
        ),
        if (!_hasArrivedAtCurrentStop)
          _NavigationBanner(
            stop: nextStop,
            onArrived: () => setState(() {
              _hasArrivedAtCurrentStop = true;
            }),
          )
        else
          _StopCard(stop: nextStop, state: state),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: PassengerManifestList(
            activeStudents: state.activeStudents,
            completedStudents: state.completedStudents,
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingPanel(BuildContext context, ActiveRideState state) {
    final loadingIds = state.studentActionMap.entries
        .where((e) => e.value == StudentActionStatus.loading)
        .map((e) => e.key).toSet();
    return IncomingRequestPanel(
      pendingStudents: state.pendingStudents,
      acceptingIds: loadingIds,
      rejectingIds: const {},
      isFull: state.ride != null &&
          state.activeStudents.length >=
              state.ride!.driverSnapshot.vehicleInfo.seatCapacity.toInt(),
      onAccept: (id) => context.read<ActiveRideBloc>()
          .add(ActiveRideIncomingStudentAccepted(studentId: id)),
      onReject: (id) => context.read<ActiveRideBloc>()
          .add(ActiveRideIncomingStudentRejected(studentId: id)),
    );
  }
}

class _NavigationBanner extends StatelessWidget {
  final RouteStop stop;
  final VoidCallback onArrived;
  const _NavigationBanner({required this.stop, required this.onArrived});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  stop.type == StopType.pickup
                      ? Icons.directions_car_rounded
                      : Icons.flag_circle_rounded,
                  color: cs.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(stop.type == StopType.pickup ? 'Heading to Pickup' : 'Heading to Drop-off',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text(stop.addressLabel, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => _launchStopDirections(context, stop),
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const Text('Navigate'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: onArrived,
                    icon: const Icon(Icons.pin_drop_rounded, size: 16),
                    label: const Text('Arrived'),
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

Future<void> _launchStopDirections(BuildContext context, RouteStop stop) async {
  final lat = stop.location.latitude;
  final lng = stop.location.longitude;
  final messenger = ScaffoldMessenger.of(context);

  final googleMapsUri = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
  );
  final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(stop.addressLabel)})');

  try {
    if (await canLaunchUrl(googleMapsUri)) {
      await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri, mode: LaunchMode.externalApplication);
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('No maps app available to start navigation.')),
      );
    }
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not open navigation: $e')),
    );
  }
}

class _StopCard extends StatelessWidget {
  final RouteStop stop;
  final ActiveRideState state;
  const _StopCard({required this.stop, required this.state});

  @override
  Widget build(BuildContext context) {
    final studentsAtStop = state.allStudents
        .where((s) => stop.studentIds.contains(s.studentId)).toList();
    final isProcessing = studentsAtStop.any(
        (s) => state.studentActionMap[s.studentId] == StudentActionStatus.loading);
    return StopProgressionCard(
      stop: stop,
      stopStudents: studentsAtStop,
      studentActionMap: state.studentActionMap,
      isButtonLoading: isProcessing,
      readOnly: false,
      onStudentTap: (student) => _handleStudentTap(context, student),
      onConfirmStop: () => _handleConfirmStop(context, studentsAtStop),
    );
  }

  void _handleConfirmStop(BuildContext context, List<RideStudent> studentsAtStop) {
    final bloc = context.read<ActiveRideBloc>();
    final isPickup = stop.type == StopType.pickup;
    final unpaid = studentsAtStop.firstWhereOrNull((s) {
      if (s.studentStatus == StudentRideStatus.cancelled) return false;
      final isHomeStop = (isPickup && s.tripDirection == TripDirection.toSchool) ||
          (!isPickup && s.tripDirection == TripDirection.fromSchool);
      return isHomeStop && s.payment.status != PaymentStatus.paid;
    });
    if (unpaid != null) {
      _handleStudentTap(context, unpaid);
    } else {
      bloc.add(ActiveRideRouteStopCompleted(
        sequenceOrder: stop.sequenceOrder,
        studentIds: studentsAtStop
            .where((s) => s.studentStatus != StudentRideStatus.cancelled)
            .map((s) => s.studentId).toList(),
        type: stop.type,
      ));
    }
  }

  void _handleStudentTap(BuildContext context, RideStudent student) {
    final bloc = context.read<ActiveRideBloc>();
    final isPickup = stop.type == StopType.pickup;
    final isHomeStop =
        (isPickup && student.tripDirection == TripDirection.toSchool) ||
        (!isPickup && student.tripDirection == TripDirection.fromSchool);
    if (isHomeStop && student.payment.status != PaymentStatus.paid) {
      PaymentConfirmSheet.show(
        context: context,
        student: student,
        onConfirm: () {
          Navigator.of(context).pop();
          bloc.add(ActiveRidePaymentConfirmed(studentId: student.studentId));
        },
        onCancel: isPickup ? () {
          Navigator.of(context).pop();
          bloc.add(ActiveRideStudentCancelled(studentId: student.studentId));
        } : null,
      );
    } else if (isPickup && student.studentStatus != StudentRideStatus.cancelled) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Mark Absence'),
          content: Text('Cancel the ride for ${student.studentSnapshot.name}?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogCtx).pop(), child: const Text('Back')),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                bloc.add(ActiveRideStudentCancelled(studentId: student.studentId));
              },
              child: const Text('Confirm Absence'),
            ),
          ],
        ),
      );
    }
  }
}

class _AllDoneCard extends StatelessWidget {
  final ActiveRideState state;
  const _AllDoneCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isCompleting = state.status == ActiveRideStatus.completing;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.primary.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle_rounded, size: 48, color: cs.primary),
          const SizedBox(height: 12),
          Text('All stops completed!', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Please verify vehicle interior before finishing.', textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.error.withValues(alpha: 0.8), fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Tapping Complete will end the live stream.', textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity, height: 50,
            child: FilledButton.icon(
              onPressed: isCompleting || !state.canCompleteRide ? null
                  : () => context.read<ActiveRideBloc>().add(const ActiveRideCompleted()),
              icon: isCompleting
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.flag_rounded),
              label: Text(isCompleting ? 'Completing...' : 'Complete Ride',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final ActiveRideState state;
  final bool isRtmpStreaming;
  final bool cameraVisible;
  final VoidCallback onToggleCamera;
  final VoidCallback onStartStream;
  final VoidCallback onStopStream;
  final VoidCallback onSwitchCamera;
  const _TopBar({required this.state, required this.isRtmpStreaming, required this.cameraVisible,
      required this.onToggleCamera, required this.onStartStream, required this.onStopStream,
      required this.onSwitchCamera});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (isRtmpStreaming) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                _PulseDot(), SizedBox(width: 5),
                Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ]),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RtmpStreamButton(onStartStream: onStartStream, onStopStream: onStopStream),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
                    padding: EdgeInsets.zero,
                    onPressed: onToggleCamera,
                    icon: Icon(cameraVisible ? Icons.videocam_rounded : Icons.videocam_off_rounded, size: 16),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
                    padding: EdgeInsets.zero,
                    onPressed: onSwitchCamera,
                    tooltip: 'Switch camera',
                    icon: const Icon(Icons.cameraswitch_rounded, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.people_rounded, color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text('${state.activeStudents.length} on board',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Camera lock toggle
// ══════════════════════════════════════════════════════════════════════════════

class _CameraLockButton extends StatelessWidget {
  final bool locked;
  final VoidCallback onTap;
  const _CameraLockButton({required this.locked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: locked ? Colors.blue.shade700 : Colors.black54,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))],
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

class _FloatingCameraPIP extends StatelessWidget {
  final CameraController? controller;
  final bool isInitialized;
  final bool isStreaming;
  final VoidCallback onHide;
  const _FloatingCameraPIP({required this.controller, required this.isInitialized,
      required this.isStreaming, required this.onHide});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100, height: 140,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isStreaming ? Colors.red : Colors.white24, width: isStreaming ? 2 : 1.5),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(fit: StackFit.expand, children: [
          isInitialized && controller != null
              ? CameraPreview(controller!)
              : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          Positioned(
            top: 4, right: 4,
            child: GestureDetector(
              onTap: onHide,
              child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54,
                  child: Icon(Icons.close, size: 12, color: Colors.white)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _anim, child: const CircleAvatar(radius: 4, backgroundColor: Colors.white));
  }
}

extension _FirstWhereOrNull<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) { if (test(e)) return e; }
    return null;
  }
}
