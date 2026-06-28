import 'dart:convert';

import 'package:esas_mobile/shared/domain/entities/location.dart';
import 'package:esas_mobile/shared/domain/services/route_service.dart';
import 'package:esas_mobile/shared/util/polyline_codec.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Road route via the Google Routes API (`directions/v2:computeRoutes`),
/// returning the decoded `routes[0].polyline.encodedPolyline`. Works with the
/// same key as the Maps SDK provided the Routes API is enabled on it.
class GoogleRouteService implements RouteService {
  final http.Client client;
  final String apiKey;

  GoogleRouteService({required this.client, required this.apiKey});

  static final Uri _endpoint =
      Uri.parse('https://routes.googleapis.com/directions/v2:computeRoutes');

  @override
  Future<List<Location>> getRoute(List<Location> waypoints) async {
    if (waypoints.length < 2) return const [];

    Map<String, dynamic> wp(Location l) => {
          'location': {
            'latLng': {'latitude': l.latitude, 'longitude': l.longitude},
          },
        };

    final body = <String, dynamic>{
      'origin': wp(waypoints.first),
      'destination': wp(waypoints.last),
      if (waypoints.length > 2)
        'intermediates':
            waypoints.sublist(1, waypoints.length - 1).map(wp).toList(),
      'travelMode': 'DRIVE',
      'polylineQuality': 'HIGH_QUALITY',
    };

    try {
      final response = await client.post(
        _endpoint,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask': 'routes.polyline.encodedPolyline',
        },
        body: json.encode(body),
      );

      if (response.statusCode != 200) {
        debugPrint(
          '[RouteService][Google] HTTP ${response.statusCode}: ${response.body}',
        );
        return const [];
      }

      final data = json.decode(response.body) as Map<String, dynamic>;
      final routes = data['routes'] as List?;
      if (routes == null || routes.isEmpty) {
        debugPrint('[RouteService][Google] no routes: ${response.body}');
        return const [];
      }

      final encoded = routes[0]['polyline']?['encodedPolyline'] as String?;
      if (encoded == null || encoded.isEmpty) return const [];

      return decodePolyline(encoded);
    } catch (e) {
      debugPrint('[RouteService][Google] error: $e');
      return const [];
    }
  }
}
