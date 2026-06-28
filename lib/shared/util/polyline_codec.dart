import 'package:esas_mobile/shared/domain/entities/location.dart';

/// Decodes a string in Google's Encoded Polyline Algorithm Format into ordered
/// [Location] points. Both the Google Routes API and OSRM (`geometries=polyline`,
/// precision 5) emit this format, so one decoder serves both.
///
/// [precision] is the decimal places baked into the encoding — 5 for Google
/// Routes and OSRM's default, 6 for OSRM `geometries=polyline6`.
List<Location> decodePolyline(String encoded, {int precision = 5}) {
  if (encoded.isEmpty) return const [];

  final factor = _pow10(precision);
  final points = <Location>[];
  int index = 0;
  int lat = 0;
  int lng = 0;
  final len = encoded.length;

  while (index < len) {
    int shift = 0;
    int result = 0;
    int b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

    points.add(Location(latitude: lat / factor, longitude: lng / factor));
  }
  return points;
}

double _pow10(int n) {
  double v = 1;
  for (var i = 0; i < n; i++) {
    v *= 10;
  }
  return v;
}
