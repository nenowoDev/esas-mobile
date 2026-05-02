import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../shared/data/models/location_log_model.dart';
import '../../../../shared/domain/entities/ride.dart';

class RideMapView extends StatefulWidget {
  final double? driverLat;
  final double? driverLng;
  final double? driverHeading;

  final List<RouteStop> stopOrder;

  final Set<String> censoredStudentIds;

  final List<LocationLogEntry> visibleTrail;

  final bool showPolyline;
  final bool cameraLockedToDriver;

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
    this.onMapCreated,
  });

  @override
  State<RideMapView> createState() => _RideMapViewState();
}

class _RideMapViewState extends State<RideMapView> {
  GoogleMapController? _controller;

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

    final remaining = widget.stopOrder
        .where((s) => s.completedAt == null)
        .toList()
      ..sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

    if (remaining.isNotEmpty) {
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
    if (!widget.cameraLockedToDriver) return;
    if (_controller == null) return;

    final latChanged = widget.driverLat != old.driverLat;
    final lngChanged = widget.driverLng != old.driverLng;

    if ((latChanged || lngChanged) &&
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
