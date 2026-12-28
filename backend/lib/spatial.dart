import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

class LatLngPt {
  const LatLngPt(this.lat, this.lng);
  final double lat;
  final double lng;
}

class PilotPlace {
  const PilotPlace({
    required this.name,
    required this.kind,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String kind;
  final double lat;
  final double lng;
}

class PilotData {
  PilotData({required this.boundary, required this.places});

  final List<LatLngPt> boundary;
  final List<PilotPlace> places;

  static PilotData load(String path) {
    final file = File(path);
    if (!file.existsSync()) {
      return PilotData(
        boundary: const [
          LatLngPt(41.39, 69.24),
          LatLngPt(41.39, 69.34),
          LatLngPt(41.33, 69.34),
          LatLngPt(41.33, 69.24),
        ],
        places: const [
          PilotPlace(name: 'School #246', kind: 'SCHOOL', lat: 41.361, lng: 69.286),
        ],
      );
    }

    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final geom = data['boundary'] as Map<String, dynamic>;
    final type = geom['type'] as String;
    final coords = geom['coordinates'] as List<dynamic>;
    final ringCoords = type == 'Polygon'
        ? coords.first as List<dynamic>
        : (coords.first as List<dynamic>).first as List<dynamic>;

    final boundary = ringCoords
        .map((pt) => LatLngPt((pt[1] as num).toDouble(), (pt[0] as num).toDouble()))
        .toList();

    final rawPlaces = (data['places'] as List<dynamic>?) ?? [];
    final places = rawPlaces
        .map((p) => PilotPlace(
              name: (p['name'] as String?) ?? 'School',
              kind: (p['kind'] as String?) ?? 'SCHOOL',
              lat: (p['lat'] as num).toDouble(),
              lng: (p['lng'] as num).toDouble(),
            ))
        .toList();

    return PilotData(boundary: boundary, places: places);
  }
}

double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusM = 6371000.0;
  final dLat = _degToRad(lat2 - lat1);
  final dLng = _degToRad(lng2 - lng1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_degToRad(lat1)) *
          math.cos(_degToRad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return earthRadiusM * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _degToRad(double deg) => deg * (math.pi / 180.0);

bool isInsidePolygon(double lat, double lng, List<LatLngPt> ring) {
  if (ring.length < 3) return false;
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final xi = ring[i].lng;
    final yi = ring[i].lat;
    final xj = ring[j].lng;
    final yj = ring[j].lat;
    final intersect = ((yi > lat) != (yj > lat)) &&
        (lng < (xj - xi) * (lat - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}

String hotspotCellKey(double lat, double lng) {
  final cellLat = (lat / 0.0011).round();
  final cellLng = (lng / 0.00145).round();
  return '$cellLat:$cellLng';
}
