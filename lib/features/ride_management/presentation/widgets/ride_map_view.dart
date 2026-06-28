import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../shared/data/models/location_log_model.dart';
import '../../../../shared/domain/entities/location.dart';
import '../../../../shared/domain/entities/ride.dart';
import '../../../../shared/domain/services/route_service.dart';

class RideMapView extends StatefulWidget {
  final double? driverLat;
  final double? driverLng;
  final double? driverHeading;

  final List<RouteStop> stopOrder;

  final Set<String> censoredStudentIds;

  final List<LocationLogEntry> visibleTrail;

  final bool showPolyline;
  final bool cameraLockedToDriver;

  /// When provided, the widget fetches the real road route from the driver
  /// through the remaining (uncompleted) stops and draws it instead of the
  /// straight dashed connector. Falls back to the straight line if no route can
  /// be computed. Pass null to keep the straight-line behaviour.
  final RouteService? routeService;

  final void Function(GoogleMapController)? onMapCreated;

  const RideMapView({
    super.key,
    this.driverLat,
    this.driverLng,
    this.driverHeading,
    required this.stopOrder,
    this.censoredStudentIds = const {},
    this.visibleTrail = const [],
    this.showPolyline = true,
    this.cameraLockedToDriver = true,
    this.routeService,
    this.onMapCreated,
  });

  @override
  State<RideMapView> createState() => _RideMapViewState();
}

class _RideMapViewState extends State<RideMapView> {
  GoogleMapController? _controller;

  // Decoded road geometry from the RouteService, drawn instead of the straight
  // dashed connector. Refetched only when the remaining-stop set changes or the
  // driver has moved meaningfully — not on every GPS tick.
  List<LatLng> _roadRoute = const [];
  String? _routeSig;

  @override
  void initState() {
    super.initState();
    _maybeFetchRoute();
  }

  List<RouteStop> get _remainingStops => widget.stopOrder
      .where((s) => s.completedAt == null)
      .toList()
    ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

  List<Location> get _routeWaypoints => [
        if (widget.driverLat != null && widget.driverLng != null)
          Location(latitude: widget.driverLat!, longitude: widget.driverLng!),
        ..._remainingStops.map((s) => s.location),
      ];

  String _signatureFor(List<Location> waypoints) {
    final driver = (widget.driverLat != null && widget.driverLng != null)
        ? '${widget.driverLat!.toStringAsFixed(3)},'
            '${widget.driverLng!.toStringAsFixed(3)}'
        : 'none';
    final stops = _remainingStops
        .map((s) =>
            '${s.sequenceOrder}:${s.location.latitude},${s.location.longitude}')
        .join('|');
    return '$driver#$stops';
  }

  Future<void> _maybeFetchRoute() async {
    final service = widget.routeService;
    if (service == null || !widget.showPolyline) return;

    final waypoints = _routeWaypoints;
    if (waypoints.length < 2) {
      if (_roadRoute.isNotEmpty && mounted) {
        setState(() {
          _roadRoute = const [];
          _routeSig = null;
        });
      }
      return;
    }

    final sig = _signatureFor(waypoints);
    if (sig == _routeSig) return; // nothing material changed
    _routeSig = sig;

    final route = await service.getRoute(waypoints);
    if (!mounted) return;
    if (_routeSig != sig) return; // superseded by a newer fetch
    setState(() {
      _roadRoute = route.map((l) => LatLng(l.latitude, l.longitude)).toList();
    });
  }

  Set<Marker> get _markers {
    final markers = <Marker>{};

    if (widget.driverLat != null && widget.driverLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: LatLng(widget.driverLat!, widget.driverLng!),
          rotation: widget.driverHeading ?? 0,
          anchor: const Offset(0.5, 0.5),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'Driver'),
          zIndexInt: 2,
        ),
      );
    }

    for (final stop in widget.stopOrder) {
      final allCensored = stop.studentIds.isNotEmpty &&
          stop.studentIds.every(widget.censoredStudentIds.contains);
      if (allCensored) continue;

      final isCompleted = stop.completedAt != null;
      final isPickup = stop.type == StopType.pickup;

      markers.add(
        Marker(
          markerId: MarkerId('stop_${stop.sequenceOrder}'),
          position: LatLng(stop.location.latitude, stop.location.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            isCompleted
                ? BitmapDescriptor.hueGreen
                : isPickup
                    ? BitmapDescriptor.hueBlue
                    : BitmapDescriptor.hueRed,
          ),
          infoWindow: InfoWindow(
            title: isPickup ? 'Pickup' : 'Drop-off',
            snippet: stop.addressLabel,
          ),
          alpha: isCompleted ? 0.4 : 1.0,
          zIndexInt: 1,
        ),
      );
    }

    return markers;
  }

  Set<Polyline> get _polylines {
    if (!widget.showPolyline) return {};

    final trailPoints = widget.visibleTrail
        .map((e) => LatLng(e.lat, e.lng))
        .toList();

    final polylines = <Polyline>{};

    if (trailPoints.length >= 2) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('trail'),
          points: trailPoints,
          color: Colors.blue.shade600,
          width: 4,
          jointType: JointType.round,
          endCap: Cap.roundCap,
          startCap: Cap.roundCap,
        ),
      );
    }

    // Remaining route. Prefer the real road geometry from the RouteService;
    // fall back to a straight dashed connector when no route is available yet.
    final remaining = _remainingStops;

    if (_roadRoute.length >= 2) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('route_road'),
          points: _roadRoute,
          color: Colors.blue.shade400,
          width: 5,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
      );
    } else if (remaining.isNotEmpty) {
      final routePoints = <LatLng>[
        if (widget.driverLat != null && widget.driverLng != null)
          LatLng(widget.driverLat!, widget.driverLng!)
        else if (trailPoints.isNotEmpty)
          trailPoints.last,
        ...remaining.map((s) => LatLng(s.location.latitude, s.location.longitude)),
      ];

      if (routePoints.length >= 2) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('route_remaining'),
            points: routePoints,
            color: Colors.blue.shade300,
            width: 3,
            patterns: [PatternItem.dash(12), PatternItem.gap(6)],
            jointType: JointType.round,
          ),
        );
      }
    }

    return polylines;
  }

  LatLng get _initialTarget {
    if (widget.driverLat != null && widget.driverLng != null) {
      return LatLng(widget.driverLat!, widget.driverLng!);
    }
    if (widget.stopOrder.isNotEmpty) {
      return LatLng(
        widget.stopOrder.first.location.latitude,
        widget.stopOrder.first.location.longitude,
      );
    }
    return const LatLng(3.1390, 101.6869);
  }

  @override
  void didUpdateWidget(RideMapView old) {
    super.didUpdateWidget(old);

    // Refresh the road route when the driver moves or stops change.
    _maybeFetchRoute();

    if (!widget.cameraLockedToDriver) return;
    if (_controller == null) return;

    final latChanged = widget.driverLat != old.driverLat;
    final lngChanged = widget.driverLng != old.driverLng;
    // Recenter when the driver moves, OR the moment the user re-locks the
    // camera after panning away (false → true transition).
    final justLocked = !old.cameraLockedToDriver;

    if ((latChanged || lngChanged || justLocked) &&
        widget.driverLat != null &&
        widget.driverLng != null) {
      _controller!.animateCamera(
        CameraUpdate.newLatLng(LatLng(widget.driverLat!, widget.driverLng!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: _initialTarget, zoom: 15),
      markers: _markers,
      polylines: _polylines,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      onMapCreated: (c) {
        _controller = c;
        widget.onMapCreated?.call(c);
      },
      onCameraMove: (_) {},
    );
  }
}
