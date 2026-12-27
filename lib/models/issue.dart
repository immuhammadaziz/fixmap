import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';

enum IssueCategory {
  pothole('pothole', Color(0xFFE11D48), Icons.circle_outlined, 50),
  streetlight('streetlight', Color(0xFFD97706), Icons.lightbulb_outline, 30),
  bin('bin', Color(0xFF16A34A), Icons.delete_outline, 30),
  waterLeak('water_leak', Color(0xFF0284C7), Icons.water_drop_outlined, 50),
  sidewalk('sidewalk', Color(0xFF7C3AED), Icons.view_week_outlined, 50),
  crossing('crossing', Color(0xFFEA580C), Icons.directions_walk, 50);

  const IssueCategory(this.id, this.color, this.icon, this.defaultRadiusM);
  final String id;
  final Color color;
  final IconData icon;
  final int defaultRadiusM;

  static IssueCategory fromId(String raw) {
    return IssueCategory.values.firstWhere(
      (c) => c.id == raw,
      orElse: () => IssueCategory.pothole,
    );
  }
}

enum IssueStatus {
  reported('REPORTED'),
  verified('VERIFIED'),
  assigned('ASSIGNED'),
  inProgress('IN_PROGRESS'),
  fixed('FIXED'),
  closed('CLOSED'),
  rejected('REJECTED'),
  reopened('REOPENED');

  const IssueStatus(this.code);
  final String code;

  String get publicCode {
    switch (this) {
      case IssueStatus.inProgress:
        return 'ASSIGNED';
      case IssueStatus.reopened:
        return 'VERIFIED';
      case IssueStatus.closed:
        return 'FIXED';
      default:
        return code;
    }
  }

  bool get isOpen =>
      this != IssueStatus.fixed &&
      this != IssueStatus.closed &&
      this != IssueStatus.rejected;
}

enum UserRole {
  citizen('CITIZEN'),
  dispatcher('DISPATCHER'),
  fieldWorker('FIELD_WORKER'),
  manager('MANAGER'),
  admin('ADMIN');

  const UserRole(this.code);
  final String code;
}

class ScoreBreakdown {
  const ScoreBreakdown({
    required this.severityPoints,
    required this.confirmPoints,
    required this.nearPlacePoints,
    required this.agePoints,
    required this.total,
    this.nearestPlaceName,
    this.nearestPlaceDistanceM,
  });

  final int severityPoints;
  final int confirmPoints;
  final int nearPlacePoints;
  final int agePoints;
  final int total;
  final String? nearestPlaceName;
  final double? nearestPlaceDistanceM;
}

class Issue {
  Issue({
    required this.id,
    required this.publicRef,
    required this.category,
    required this.severity,
    this.severityAi,
    required this.status,
    required this.lat,
    required this.lng,
    required this.address,
    required this.note,
    required this.confirmations,
    required this.reportCount,
    required this.createdAt,
    this.dueAt,
    this.fixedAt,
    this.assignedCrew,
    this.beforePhotoLabel,
    this.afterPhotoLabel,
    this.hasApprovedBefore = true,
    this.hasApprovedAfter = false,
    this.needsReview = false,
    required this.score,
    required this.breakdown,
    this.followedByMe = false,
    this.confirmedByMe = false,
    this.reportedByMe = false,
  });

  final String id;
  final String publicRef;
  IssueCategory category;
  int severity;
  final int? severityAi;
  IssueStatus status;
  final double lat;
  final double lng;
  final String address;
  final String note;
  int confirmations;
  int reportCount;
  final DateTime createdAt;
  DateTime? dueAt;
  DateTime? fixedAt;
  String? assignedCrew;
  final String? beforePhotoLabel;
  String? afterPhotoLabel;
  bool hasApprovedBefore;
  bool hasApprovedAfter;
  bool needsReview;
  int score;
  ScoreBreakdown breakdown;
  bool followedByMe;
  bool confirmedByMe;
  bool reportedByMe;

  LatLng get point => LatLng(lat, lng);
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

class OfflineReportDraft {
  OfflineReportDraft({
    required this.id,
    required this.category,
    required this.severity,
    required this.lat,
    required this.lng,
    required this.note,
    required this.createdAt,
    this.photoName,
  });

  final String id;
  final IssueCategory category;
  final int severity;
  final double lat;
  final double lng;
  final String note;
  final DateTime createdAt;
  final String? photoName;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.id,
        'severity': severity,
        'lat': lat,
        'lng': lng,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'photoName': photoName,
      };

  factory OfflineReportDraft.fromJson(Map<String, dynamic> json) {
    return OfflineReportDraft(
      id: json['id'] as String,
      category: IssueCategory.fromId(json['category'] as String),
      severity: (json['severity'] as num).toInt(),
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      note: (json['note'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      photoName: json['photoName'] as String?,
    );
  }
}

class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.actorRole,
    required this.targetRef,
    required this.timestamp,
  });

  final String id;
  final String action;
  final String actorRole;
  final String targetRef;
  final DateTime timestamp;
}
