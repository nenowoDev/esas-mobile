import 'dart:convert';

import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:esas_mobile/shared/domain/services/route_service.dart';
import 'package:esas_mobile/shared/util/polyline_codec.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Road route via a public OSRM server — free, keyless, no billing. Defaults to
/// the OSRM demo server (no SLA, may rate-limit); used as a fallback when the
/// Google Routes call fails.
class OsrmRouteService implements RouteService {
  final http.Client client;
  final String baseUrl;

  OsrmRouteService({
    required this.client,
    this.baseUrl = 'https://router.project-osrm.org',
  });

  @override
  Future<List<Location>> getRoute(List<Location> waypoints) async {
    if (waypoints.length < 2) return const [];

    // OSRM expects {lon},{lat} pairs separated by ';'.
    final coords =
        waypoints.map((l) => '${l.longitude},${l.latitude}').join(';');
    final url = Uri.parse(
      '$baseUrl/route/v1/driving/$coords?overview=full&geometries=polyline',
    );

    try {
      final response = await client.get(url);
      if (response.statusCode != 200) {
        debugPrint(
          '[RouteService][OSRM] HTTP ${response.statusCode}: ${response.body}',
        );
        return const [];
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      if (data['code'] != 'Ok') {
        debugPrint('[RouteService][OSRM] code=${data['code']}');
        return const [];
      }

      final routes = data['routes'] as List?;
      if (routes == null || routes.isEmpty) return const [];

      final encoded = routes[0]['geometry'] as String?;
      if (encoded == null || encoded.isEmpty) return const [];

      // OSRM default geometry precision is 5 (matches Google).
      return decodePolyline(encoded);
    } catch (e) {
      debugPrint('[RouteService][OSRM] error: $e');
      return const [];
    }
  }
}
