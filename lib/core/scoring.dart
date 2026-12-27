import 'dart:math' as math;
import '../models/issue.dart';
import 'geo.dart';

class ScoringWeights {
  const ScoringWeights({
    this.version = 1,
    this.severityPer = 12,
    this.confirmPer = 4,
    this.nearPlacePoints = 14,
    this.nearPlaceRadiusM = 150,
    this.agePerDay = 1,
  });

  final int version;
  final int severityPer;
  final int confirmPer;
  final int nearPlacePoints;
  final int nearPlaceRadiusM;
  final int agePerDay;
}

ScoreBreakdown computePriorityScore({
  required int severity,
  required int confirmations,
  required double lat,
  required double lng,
  required DateTime createdAt,
  required List<PilotPlace> places,
  ScoringWeights weights = const ScoringWeights(),
  DateTime? now,
}) {
  final sevPts = math.min(60, math.max(1, severity) * weights.severityPer);
  final confPts = math.min(20, math.max(0, confirmations) * weights.confirmPer);

  String? nearestName;
  double? nearestDist;
  for (final p in places) {
    final d = distanceMeters(lat, lng, p.lat, p.lng);
    if (d <= weights.nearPlaceRadiusM && (nearestDist == null || d < nearestDist)) {
      nearestDist = d;
      nearestName = p.name;
    }
  }
  final placePts = nearestDist != null ? weights.nearPlacePoints : 0;

  final daysOpen = math.max(0, (now ?? DateTime.now()).difference(createdAt).inDays);
  final agePts = math.min(6, daysOpen * weights.agePerDay);

  final total = math.min(100, sevPts + confPts + placePts + agePts);
  return ScoreBreakdown(
    severityPoints: sevPts,
    confirmPoints: confPts,
    nearPlacePoints: placePts,
    agePoints: agePts,
    total: total,
    nearestPlaceName: nearestName,
    nearestPlaceDistanceM: nearestDist,
  );
}

DateTime dueDateForSeverity(int severity, DateTime createdAt) {
  if (severity >= 5) return createdAt.add(const Duration(hours: 24));
  if (severity == 4) return createdAt.add(const Duration(hours: 72));
  if (severity == 3) return createdAt.add(const Duration(days: 7));
  return createdAt.add(const Duration(days: 30));
}
