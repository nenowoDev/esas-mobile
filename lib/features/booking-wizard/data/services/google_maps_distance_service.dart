import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:esas_mobile/shared/domain/entities/location.dart';
import '../../domain/services/distance_service.dart';

class GoogleMapsDistanceService implements DistanceService {
  final http.Client client;
  final String apiKey;

  GoogleMapsDistanceService({required this.client, required this.apiKey});

  @override
  Future<double> getDistanceInKm(Location origin, Location destination) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/distancematrix/json'
        '?origins=${origin.latitude},${origin.longitude}'
        '&destinations=${destination.latitude},${destination.longitude}'
        '&key=$apiKey',
      );

      final response = await client.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final topStatus = data['status'];
        if (topStatus == 'OK') {
          final element = data['rows'][0]['elements'][0];
          final elementStatus = element['status'];
          if (elementStatus == 'OK') {
            final int distanceInMeters = element['distance']['value'];
            return distanceInMeters / 1000.0;
          }
          debugPrint(
            '[DistanceService] element status=$elementStatus for '
            '(${origin.latitude},${origin.longitude})->'
            '(${destination.latitude},${destination.longitude}) — using haversine',
          );
        } else {
          debugPrint(
            '[DistanceService] top status=$topStatus '
            'error_message="${data['error_message'] ?? ''}" — using haversine',
          );
        }
      } else {
        debugPrint(
          '[DistanceService] HTTP ${response.statusCode}: ${response.body} — using haversine',
        );
      }

      return _estimateDistanceInKm(origin, destination);
    } catch (e) {
      debugPrint('[DistanceService] request error: $e — using haversine');
      return _estimateDistanceInKm(origin, destination);
    }
  }

  double _estimateDistanceInKm(Location origin, Location destination) {
    const double earthRadiusKm = 6371.0;
    const double roadFactor = 1.3;

    double toRad(double deg) => deg * pi / 180.0;

    final dLat = toRad(destination.latitude - origin.latitude);
    final dLng = toRad(destination.longitude - origin.longitude);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(toRad(origin.latitude)) *
            cos(toRad(destination.latitude)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadiusKm * c * roadFactor;
  }
}
