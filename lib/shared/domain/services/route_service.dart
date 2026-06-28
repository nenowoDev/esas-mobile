import 'package:esas_mobile/shared/domain/entities/location.dart';

abstract class RouteService {
  /// Returns the road-following polyline (ordered geo points) connecting
  /// [waypoints] in order — first is the origin, last the destination, any in
  /// between are intermediate stops. Returns an empty list when fewer than two
  /// waypoints are given or no route could be computed (caller falls back to a
  /// straight line).
  Future<List<Location>> getRoute(List<Location> waypoints);
}
