import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:esas_mobile/shared/domain/services/route_service.dart';
import 'package:flutter/foundation.dart';

/// Tries each [RouteService] in order and returns the first non-empty route.
/// Wired as Google Routes → OSRM, so a denied/over-quota Google key degrades to
/// the free OSRM server, and only if both fail does the caller fall back to a
/// straight line.
class FallbackRouteService implements RouteService {
  final List<RouteService> providers;

  FallbackRouteService(this.providers);

  @override
  Future<List<Location>> getRoute(List<Location> waypoints) async {
    for (final provider in providers) {
      final route = await provider.getRoute(waypoints);
      if (route.isNotEmpty) return route;
      debugPrint(
        '[RouteService] ${provider.runtimeType} returned no route — trying next',
      );
    }
    return const [];
  }
}
