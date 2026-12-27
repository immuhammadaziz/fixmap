import 'dart:math' as math;
import 'package:latlong2/latlong.dart';

/// Haversine distance in metres between two WGS84 coordinates.
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusM = 6371000.0;
  final dLat = _degToRad(lat2 - lat1);
  final dLng = _degToRad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_degToRad(lat1)) *
          math.cos(_degToRad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusM * c;
}

double _degToRad(double deg) => deg * (math.pi / 180.0);

/// Ray-casting point-in-polygon check over a closed boundary ring.
bool isInsidePolygon(double lat, double lng, List<LatLng> ring) {
  if (ring.length < 3) return false;
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final xi = ring[i].longitude;
    final yi = ring[i].latitude;
    final xj = ring[j].longitude;
    final yj = ring[j].latitude;

    final intersect = ((yi > lat) != (yj > lat)) &&
        (lng < (xj - xi) * (lat - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}

/// Rounds coordinates into ~120 m grid cells for recurring hotspot clustering.
String hotspotCellKey(double lat, double lng) {
  final cellLat = (lat / 0.0011).round();
  final cellLng = (lng / 0.00145).round();
  return '$cellLat:$cellLng';
}
